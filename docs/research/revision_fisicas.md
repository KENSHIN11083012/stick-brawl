# Revision del plan: lente fisicas

> Material de apoyo generado el 2026-10-07 por agentes de investigacion. **Si contradice `docs/PLAN.md`, manda `docs/PLAN.md`.**
> Nada de esto se ejecuto en Godot: los datos marcados como no verificados se comprueban en la sub-fase que los usa.

## Veredicto

Las APIs y nombres citados existen en Godot 4.7 tal como los escribe el borrador, y las decisiones de fondo (PD por script, cuerpos hermanos bajo raíz fija, impulso repartido, 120 Hz) son correctas. Pero desde la lente de físicas el plan no es ejecutable sin adivinar, y dos puntos obligan a rehacer trabajo si se ejecutan así:
1) El spike A/B, que es la única decisión irreversible ("no se cambia después"), no es válido como está. Godot cae en silencio a GodotPhysics2D si "Rapier2D" no está registrado, y el monitor de tiempo de física no sirve en corridas headless cortas. Además elige motor sin probar nada de lo que piden las fases 2-8 (Area2D, cuerpos congelados, pausa, respawn, plataformas atravesables).
2) La tabla de capas 5.4 no separa layer de mask, no es simétrica como afirma y no cubre títeres, armas en mano ni plataformas atravesables. Con la regla OR de Rapier, un mundo con máscara "simétrica" impide atravesar plataformas.
Problemas serios adicionales: "normalizado por inercia" no dice qué inercia (con la propia del cuerpo las piernas responden ~2.8x más lento que lo especificado); los criterios de Fase 1 son aritméticamente correctos pero débiles o triviales (marcha a 150 px/s, impulso en aire libre que no estira nada, 4 ms que no discrimina); y el knockback omite el decaimiento que recomendaba la investigación y no define zonas de muerte, así que "a 120 % saca de pantalla" no es comprobable.
Todo lo numérico es cálculo analítico mío; no ejecuté Godot.

## Problemas

### [blocker] Fase 1 (spike A/B) y 5.8

El brazo B del spike puede correr sobre Godot Physics sin que nadie lo note. Si physics/2d/physics_engine nombra un servidor no registrado (extensión no cargada porque falta .godot/extension_list.cfg, DLL bloqueado o nombre mal escrito), Godot usa el servidor por defecto sin warning ni error. El borrador no tiene ninguna comprobación de identidad del motor ni dice cómo se conmuta A/B desde la CLI (no existe flag --physics-engine).

- **Evidencia:** main.cpp rama 4.7, L382-387: new_server(GLOBAL_GET(...)); si devuelve null -> new_default_server() con el comentario 'Physics server not found, Use the default physics' y sin WARN_PRINT. https://raw.githubusercontent.com/godotengine/godot/4.7/main/main.cpp . ProjectSettings 4.7 documenta res://override.cfg como mecanismo de override. README de Rapier: el motor se llama exactamente 'Rapier2D'.
- **Arreglo:** 1) Conmutar con override.cfg: tools/physics_a.cfg = '[physics]\n2d/physics_engine="GodotPhysics2D"' y tools/physics_b.cfg = '[physics]\n2d/physics_engine="Rapier2D"'; run_scene.ps1 -Engine A|B copia el elegido a res://override.cfg antes de lanzar y lo borra al terminar (override.cfg en .gitignore). 2) Antes de la primera corrida B ejecutar siempre '--headless --import'. 3) Test T0 obligatorio al arrancar cada escenario: sonda asimétrica (RigidBody2D A con layer=bit 20 y mask=0 cae sobre StaticBody2D B con layer=bit 21 y mask=bit 20; en Godot Physics A lo atraviesa, en Rapier se apoya). El resultado se escribe en el JSON como engine_detected; si no coincide con --expect-engine se imprime 'ERROR: ENGINE_MISMATCH' y quit(2). Además loguear PhysicsServer2D.get_class().

### [blocker] Fase 1, criterio '< 4 ms de física por frame'

El criterio no es medible con el monitor obvio y el umbral no discrimina. Performance.TIME_PHYSICS_PROCESS es el máximo (no la media) y solo se actualiza cuando se acumula 1 s de tiempo real; en headless con --fixed-fps 120 una corrida de 1200 ticks puede durar menos de 1 s real y el monitor queda en 0, con lo que el criterio pasa en falso. Además 4 ms para 44 cuerpos y 40 joints es tan holgado que no separa A de B.

- **Evidencia:** main.cpp 4.7 L5049-5050 (physics_process_max = MAX(...)), L5121-5140 (if frame > 1000000 -> set_physics_process_time(physics_process_max); physics_process_max = 0). Presupuesto real por tick a 120 Hz: 8.33 ms.
- **Arreglo:** Medir reloj de pared en debug_harness.gd: guardar Time.get_ticks_usec() en cada _physics_process y acumular las diferencias entre ticks consecutivos durante 3600 ticks o más (headless, --fixed-fps 120), descartando los 120 primeros. Reportar mean_ms y p99_ms y restar la línea base de una escena vacía. Criterio: 4 stickmen dinámicos + 12 cuerpos sueltos -> media <= 1.5 ms/tick y p99 <= 4 ms. Sustituir 'por frame' por 'por tick de física'.

### [blocker] 5.4 Capas de colisión

La tabla no es implementable ni simétrica. (a) Solo dice 'choca con', sin separar collision_layer de collision_mask. (b) Las filas 10/11/12 detectan hurtbox pero la fila hurtbox solo lista hitbox, así que es asimétrica tal como está escrita. (c) Hacer el mundo 'simétrico' (su mask incluye jugadores) impide bajo Rapier que un ragdoll atraviese una plataforma quitándose un bit de su mask, porque Rapier colisiona si cualquiera de los dos lados enmascara al otro; en Godot Physics sí lo atravesaría, y el comportamiento diverge justo en plataformas atravesables. (d) No cubre títeres remotos, arma en mano, arma lanzada contra quien la lanza, proyectil contra su dueño, máscara del cast de suelo ni del hitscan. (e) Si los títeres cinemáticos quedan en las capas 2-5, el ragdoll local choca contra extremidades de masa infinita con 100 ms de retraso; cada peer ve un resultado distinto y entran impulsos sin límite en los joints.

- **Evidencia:** Godot Physics es direccional: collide_A = A dinámico && (B.layer & A.mask) (godot_body_pair_2d.cpp L254-260, godot_collision_object_2d.h L192-198). Rapier README, Limitations: '(A.layer & B.mask) != 0 || (B.layer & A.mask) != 0'. Los cuerpos KINEMATIC reciben velocidad = desplazamiento/p_step (godot_body_2d.cpp L560-566) y empujan a los dinámicos.
- **Arreglo:** Sustituir la tabla por la del bloque 'Tabla de capas corregida'. Regla de diseño: 'mismo resultado con semántica direccional (Godot) y OR (Rapier): todo lo estático o solo-detectado lleva mask=0; solo el lado que reacciona o detecta lleva mask; los pares dinámico-dinámico se enmascaran mutuamente o ninguno'. Añadir constante PLAYERS_COLLIDE:=false para v1: los cuerpos de distintos jugadores no chocan y el contacto es solo hitbox/hurtbox. Las capas por jugador se conservan para poder activarlo después.

### [major] Fase 1 (spike A/B): alcance y criterio de decisión

El motor se elige de forma irreversible midiendo solo de pie/caminar/saltar/impulso/tiempo, antes de que existan las piezas que las fases 2-8 necesitan del motor: Area2D (hitbox, recogida, trampas), cuerpos congelados movidos por script (títeres), raycast contra áreas (balas), proyectiles con CCD, pausa, respawn repetido y plataformas atravesables. Tampoco hay regla de desempate, presupuesto de tuning ni definición del plan B.

- **Evidencia:** La página de progreso de Rapier marca 'Area: Not implemented in Rapier Lib' mientras el addon trae rapier_area_2d.gd y el changelog v0.35.3 dice 'Fixes to area vs area'; es ambiguo y hay que probarlo. El changelog lista 'fix freeze mode' dos veces. Bugs abiertos de Rapier según la investigación: #610 (CCD entre dinámicos rápidos), #640 (deadlock del solver paralelo), #529 (stutter de rotación). Godot #63814 (despausar con PROCESS_MODE_DISABLED desconecta un PinJoint2D) sigue abierto.
- **Arreglo:** Añadir a la Fase 1 la matriz T0-T12 del bloque 'Matriz del spike A/B' y esta regla exacta: (1) T0 inválido = corrida descartada. (2) Se afina primero en A con un máximo de 2 sesiones; B corre con el mismo stickman_config.tres y solo puede tocar physics/rapier/solver/*. (3) Si A pasa todas las obligatorias (T1-T5, T7-T10, T12) se elige Godot Physics aunque B también pase. (4) Rapier solo si A falla alguna obligatoria agotado el presupuesto y B las pasa todas. (5) Si ambos fallan T1-T4, plan B de control definido así: en _integrate_forces de cada segmento, state.angular_velocity = lerpf(state.angular_velocity, clampf(err*GAIN, -W_MAX, W_MAX), BLEND*muscle_strength) con GAIN=25 1/s, W_MAX=20 rad/s, BLEND=0.5 (estable porque GAIN*dt=0.21 < 1), repetido solo en A. (6) Cada test corre 5 veces con empujón inicial aleatorio de hasta 50 px/s y deben pasar las 5. Resultados en docs/spike_fisicas.md y VERSIONS.md.

### [major] 5.3 Músculos (control PD)

'Ganancias normalizadas por inercia' no dice qué I. Leída literalmente (inercia propia del RigidBody2D respecto a su centro, que es lo que devuelve el ejemplo de la doc) la articulación queda mucho más blanda de lo especificado: para el muslo I propia ~90.7 frente a ~695 efectiva respecto al pivote de cadera con la pantorrilla colgando, así que 5 Hz nominales son ~1.8 Hz reales. Si se usa la inercia de la cadena rígida en pose de reposo (~1344 con pierna estirada), al plegar la pierna la inercia real baja ~3x y el PD se vuelve inestable por encima de ~6 Hz. Tampoco se dice cuándo leer la inercia, ni el límite de estabilidad, ni cómo se satura el torque.

- **Evidencia:** Godot aproxima la cápsula como rectángulo: I = m*((2r)^2 + h^2)/12 (godot_shape_2d.cpp L461-464); integra semi-implícito, primero velocidades con amortiguación multiplicativa y luego fuerza (godot_body_2d.cpp L577-593). Para ese integrador, x''=-(Kp/I)x-(Kd/I)x' es estable si S = (Kp*dt^2 + 2*Kd*dt)/I < 4 (derivación mía por criterio de Jury). A 120 Hz con zeta=1 el límite teórico es f < 15.8 Hz. La doc de RigidBody2D.inertia indica que la propiedad no refleja el valor automático; _inv_inertia vale 0 en cuerpos congelados (godot_body_2d.cpp L112-118).
- **Arreglo:** Escribir en 5.3: (1) Fijar la inercia explícita por segmento en stickman_config (body.inertia = m*((2r)^2+h^2)/12; cabeza m*r^2/2) para que A y B usen el mismo número y no haya que leer el servidor. (2) I_eff de cada articulación, calculada una vez en _ready: I_eff = I_hijo + m_hijo*|c_hijo - pivote|^2 + suma de M_subárbol_k*|pivote_k - pivote|^2 sobre las articulaciones distales del hijo (subárboles como masas puntuales en su bisagra; no depende de la pose y nunca sobrestima). (3) Kp = I_eff*wn^2, Kd = 2*zeta*I_eff*wn. (4) assert en _ready y test GUT: S = (Kp*dt^2 + 2*Kd*dt)/I_eff <= 2.0 por articulación, y <= 3.0 con el resorte de límite sumado. (5) Rangos a 120 Hz: extremidades 4-6 Hz; torso 6-8.5 Hz con zeta=1 (9 Hz solo con zeta <= 0.9). (6) Saturación: err = clampf(angle_difference(actual, objetivo), -1.0, 1.0). (7) El PD nunca corre sobre cuerpos congelados. Ver bloque 'Especificación del stickman'.

### [major] 5.3 Músculos y dibujo: espacio de la pose y tabla de poses

No se define si el ángulo objetivo es global o relativo al padre, ni la convención de signo, ni existe tabla de poses (pose_library.gd aparece en el árbol sin contenido). 'Torque igual y opuesto al padre' implica espacio de articulación, pero 'torque de erguido en pecho y cadera' es espacio mundo; mezclarlos sin regla hace que las piernas sigan al torso inclinado y se caiga. 'Espejar la pose' tampoco dice qué pasa con los rangos de límites.

- **Evidencia:** En Godot 2D la rotación positiva es horaria en pantalla: un muslo con pivote arriba y rotación > 0 lleva el pie hacia -X. La doc de 4.7 incluye angle_difference() y wrapf() en @GlobalScope.
- **Arreglo:** Añadir a 5.3: (a) La escena se autora de pie con rotation=0 en los 11 cuerpos; cada ángulo de pose es una desviación respecto a esa pose. (b) Los ángulos de datos son 'adelante-positivo' y se convierten con theta = -facing * theta_adelante; al voltear se niegan objetivos y rangos ([min,max] pasa a [-max,-min]) sin tocar cuerpos. (c) Campo space por articulación: WORLD para cadera, pecho y muslos (sin reacción al padre: fuerza trampa estilo Landfall); PARENT para cuello, hombros, codos y rodillas (con -tau al padre). (d) Tabla inicial del bloque 'Tabla de poses'. (e) Recurso JointSpec con child, parent, space, freq_hz, zeta, limit_min, limit_max.

### [major] 5.3 Equilibrio (balance.gd)

Especificación incompleta y con dos fallos. (1) Un ShapeCast2D hijo de la cadera rota con ella (target_position es local), así que deja de apuntar hacia abajo en cuanto la cadera se inclina. (2) Con el resorte-amortiguador dimensionado para la masa total pero aplicado solo a la cadera (2.5 kg), el término amortiguador da c*dt/m = 1.73 con fs=3.5 Hz y zeta=1; el límite es 2, así que al aterrizar a 485 px/s la cadera casi rebota. Faltan también altura objetivo, longitud del cast, máscara, histéresis de 'en suelo', tope de fuerza y qué hacer con plataformas atravesables.

- **Evidencia:** M total = 11.8 kg (suma de las masas del borrador; la investigación decía 11.3). c = 2*zeta*M*ws = 2*11.8*22 = 519; 519/120/2.5 = 1.73. Hundimiento estático sin feedforward: g/ws^2 = 980/484 = 2.0 px, compatible con el +-10 % (5 px) del criterio.
- **Arreglo:** Escribir: cast de CircleShape2D r=6 lanzado en global, con ShapeCast2D hijo de la raíz (no de la cadera) recolocado en la cadera cada tick + force_shapecast_update(), o con direct_space_state.cast_motion(); longitud 78 px, mask = world_solid|world_oneway, sin jugadores ni armas. h_obj = 52 px (centro de cadera sobre el suelo). F_up = clampf(M*(0.9*g + ws^2*(h_obj-h) - 2*zeta*ws*v_up), 0, 4*M*g) * muscle_strength, con fs=3.5 Hz y zeta=1, repartida entre cadera, pecho y cabeza en proporción a su masa (c*dt/m baja a 0.72). 'En suelo' si h <= h_obj+6 (sale con h > h_obj+12) y normal a menos de 50 grados de la vertical. Erguido: PD WORLD en cadera y pecho hacia facing*lean, con lean 0.10 rad corriendo.

### [major] 5.3 Locomoción y Fase 1 (caminar/saltar)

No se especifica qué fuerza mueve al stickman en horizontal (un ciclo de piernas por fricción no garantiza avance) ni cómo se aplica el salto. Los criterios son coherentes pero pobres: 300 px en 2 s es 150 px/s, 1.4 alturas de cuerpo por segundo, casi 13 s para cruzar 1920 px. Salto de 120 px con g=980 implica v0 = 485 px/s y 0.99 s en el aire: es factible, pero 1.1 alturas de cuerpo no alcanza una plataforma a 150 px.

- **Evidencia:** v0 = sqrt(2*g*h): 120 px -> 485 px/s; 200 px -> 626 px/s (1.28 s de vuelo); con g=1400, 200 px -> 748 px/s (1.07 s).
- **Arreglo:** Añadir: empuje horizontal F_x = M*clampf((v_obj - v_x)*12, -a_max, a_max) repartido en cadera y pecho, con run_speed = 420 px/s, a_max = 2800 px/s^2 en suelo y 1400 en aire. Salto: para los 11 cuerpos apply_central_impulse(m_i*(Vector2(v_i.x, -jump_v0) - v_i)), que fija la velocidad vertical de todos y no estira joints; jump_v0 = 626 px/s (ápice 200 px). Criterios: recorre 600 px en <= 1.7 s; frena a < 30 px/s en <= 0.3 s; ápice de cadera 200 +-20 px sobre h_obj; tras aterrizar vuelve al criterio de pie en <= 1 s. Todo en stickman_config.tres.

### [major] 5.5 Knockback y Fase 1 (impulso 1080 px/s) y Fase 4

(1) La prueba 'impulso de 1080 px/s sin separación > 6 px' es trivial: el mismo cambio de velocidad en los 11 cuerpos es una traslación rígida y no estira nada; lo que estira es el choque contra pared o suelo y el tope de velocidad. (2) El borrador quitó dos cosas de la investigación: anular la velocidad previa (sin eso 'depende solo de %, peso y ataque' es falso) y la desaceleración de 730 px/s^2 durante el hitstun; sin decidir si el lanzamiento es balístico, los valores de Smash no se trasladan. (3) No hay distancias de zonas de muerte ni ataque de referencia, así que 'a 120 % saca de pantalla' no es comprobable. (4) Si se retoca la gravedad (980-1400) cambian todos los % de KO. (5) No se dice si p es el % antes o después de sumar el daño. (6) 'Parte golpeada' no existe con hurtbox única en el torso.

- **Evidencia:** 150*7.2 = 1080 es correcto. Balístico con g=980, ángulo 40 grados, plataforma de 1200 px y zona de muerte en x=+-1260, y=+680: sale del escenario con v > 773 px/s (KB 107) y KO lateral directo con v > 873 px/s (KB 121). Ataque d=10, bkb=30, kbg=100, w=100: KB = 0.84*p + 48; p=10 -> KB 56.4 -> 406 px/s (alcance 166 px, ápice 35 px); p=120 -> KB 148.8 -> 1071 px/s -> cruza x=1260 en ~1.5 s. Con el decaimiento de 730 px/s^2 ese mismo golpe se detiene a ~600 px en horizontal y no hay KO. En la fórmula de Smash p es el % después del golpe (investigación, SmashWiki).
- **Arreglo:** Sustituir por el bloque 'Knockback y constantes derivadas'. Resumen: v1 balístico, sin decaimiento, declarado explícitamente; LAUNCH_K = 7.2*sqrt(g/980); p es el % después de sumar el daño; aplicación con apply_central_impulse(m_i*(v_launch + 0.2*v_com - v_i)) y apply_torque_impulse(I_i*(spin_i - w_i)), más 15 % extra en el cuerpo más cercano al punto de impacto; V_MAX = 2600 px/s recortado en el origen. Test de Fase 1: lanzar a 1080 y a 2600 px/s contra una pared de 48 px a 300 px y contra el suelo a 45 grados -> separación máxima de anclas <= 6 px, <= 1 px a los 0.5 s, ningún cuerpo al otro lado, sin NaN. Fase 4: nivel de referencia (plataforma 1200 px; blast Rect2 x=+-1260, arriba -1000, abajo +680) y golpe de referencia (10 %, bkb 30, kbg 100, 40 grados): con p=10 la víctima queda a 130-200 px y sigue viva; con p=120 muere por el borde lateral en 1.2-1.8 s.

### [major] 5.3 Límites (joint_limits.gd) y muscle_strength

(1) 'Resorte fuerte' sin número: sumado al PD del músculo puede cruzar el límite de estabilidad. Con Kp_límite = 4x y amortiguación crítica propia, una extremidad a 6 Hz da S = 4.26 > 4, inestable a 120 Hz. (2) 'Todo multiplicado por muscle_strength' aplicado también a los límites deja que en hitstun (0.1) rodillas y codos se doblen al revés y las extremidades giren sin freno. (3) No hay rangos.

- **Evidencia:** S = (suma Kp*dt^2 + 2*suma Kd*dt)/I con dt=1/120. Músculo 6 Hz zeta=1 más límite a 12 Hz zeta=1: 0.49 + 2*1.885 = 4.26. Con límite solo resorte de 3*Kp y la amortiguación del músculo: 0.39 + 1.26 = 1.65.
- **Arreglo:** Escribir: límite = resorte unilateral tau = 3*Kp_músculo*exceso, sin amortiguador propio, y además se recorta el objetivo del PD al rango. Los límites y un 15 % de la amortiguación (BASE_DAMP = 0.15) no se multiplican por muscle_strength. Rangos iniciales adelante-positivo en grados: cuello -35..35; cintura -20..35; hombro -60..175; codo 0..145; cadera -35..110; rodilla -140..0. Cuerpos: angular_damp_mode = DAMP_MODE_REPLACE con angular_damp 4 en extremidades y 2 en torso.

### [major] 5.3/5.6 Títeres remotos (modelo físico)

'freeze=true + FREEZE_MODE_KINEMATIC' para los 11 cuerpos remotos tiene tres problemas: (1) un cuerpo cinemático barre y empuja a los dinámicos con la velocidad implícita desplazamiento/p_step; un teletransporte de respawn de 2000 px equivale a 240000 px/s. (2) Como Engine.time_scale multiplica el paso de física, durante el hit-stop (0.05) un títere movido con tiempo de red tiene velocidades implícitas 20x mayores, y con time_scale = 0 hay división por cero. (3) Quedan 10 PinJoint2D inútiles entre cuerpos congelados. Tampoco está probado que mover cada tick un RigidBody2D congelado esté libre de la regresión #120671.

- **Evidencia:** godot_body_2d.cpp L560-566: linear_velocity = motion / p_step. main.cpp L5001 y L5041: physics_process(physics_step * time_scale) y step(physics_step * time_scale). Doc FREEZE_MODE_STATIC: 'can be only moved by user code and doesn't collide with other bodies along its path'; KINEMATIC: 'collides with other bodies along its path when moved'.
- **Arreglo:** Con PLAYERS_COLLIDE=false: títere = misma escena con, antes de add_child, freeze=true, freeze_mode=FREEZE_MODE_STATIC, collision_mask=0 en los 11 cuerpos y los 10 PinJoint2D liberados (queue_free); las hurtbox hijas siguen activas. puppet_driver escribe global_position/rotation en _physics_process. Respawn del títere = reinstanciar, igual que el local. Regla global: Engine.time_scale nunca vale 0 (mínimo 0.05). Solo si más adelante se activa PLAYERS_COLLIDE se pasa a FREEZE_MODE_KINEMATIC, y entonces el teletransporte se hace con las colisiones desactivadas ese tick.

### [major] 5.4/5.5 Detección con Area2D (zonas de muerte, hurtbox, trampas)

(1) Las zonas de muerte detectan la hurtbox: si la invencibilidad de respawn se implementa desactivando la hurtbox (lo habitual), un jugador invencible que cae al vacío no muere y tampoco puede recoger armas. (2) El solapamiento de Area2D es discreto: a 2600 px/s un cuerpo avanza 21.7 px por tick y una zona fina puede no detectarlo nunca. (3) Hurtbox única en el torso (~20x45 px en un stickman de 110 px) hace fallar golpes a cabeza y piernas, y sin deduplicación un hitbox activo 0.1 s puede golpear varias veces. (4) Hitbox compartido en una sola capa: no se dice cómo se evita golpearse a uno mismo.

- **Evidencia:** 2600/120 = 21.7 px por tick. El borrador (5.6) ya hace que el host valide la invencibilidad, lo que es compatible con dejar la hurtbox siempre activa.
- **Arreglo:** (a) Zona de muerte sin física: el dueño comprueba cada tick blast_rect.has_point(cadera.global_position); funciona igual en ambos motores y en headless. (b) La invencibilidad es un flag en MatchState que valida el host; la hurtbox nunca se desactiva. (c) Tres hurtbox (cabeza, pecho, cadera) con el mismo owner_slot; cada instancia de ataque lleva attack_id y el host descarta pares (attack_id, víctima) repetidos. (d) Todo hitbox lleva owner_slot y se ignora si coincide con el de la hurtbox; al reflejarse con parry cambia de owner_slot. (e) Las Area2D de trampas tienen grosor mínimo de 48 px.

### [major] 5.3/5.4 y Fase 8: plataformas atravesables con ragdoll

El borrador promete plataformas atravesables (Fase 8) sin decir cómo con un cuerpo de 11 segmentos. one_way_collision se evalúa por forma: el ragdoll queda a horcajadas (piernas abajo, torso arriba) y los joints se estiran. Además el cast de suelo ve la plataforma en cuanto la cadera la supera durante la subida y el resorte de pie da un tirón. Como condiciona las capas (Fase 0) y el motor (Fase 1), hay que fijarlo ahora.

- **Evidencia:** La investigación (área ragdoll) ya advertía que one_way_collision con extremidades RigidBody2D es poco fiable. Godot 4.7 trae CollisionShape2D.one_way_collision_direction, pero sigue siendo por forma.
- **Arreglo:** No usar one_way_collision. Capa propia world_oneway (bit 2) con mask=0 y este script en el stickman: el bit 2 está en la mask de los 11 cuerpos solo si todo el cuerpo está por encima de la plataforma, es decir, si un cast hacia abajo desde la cadera con mask=bit 2 da distancia >= (punto más bajo del ragdoll - y de la cadera) - 2 px y la velocidad vertical de la cadera es hacia abajo o nula. Bajar con abajo+salto quita el bit durante 0.35 s. Añadir el test T12 al spike.

### [minor] 5.1 Ajustes de project.godot

Los nombres están abreviados y faltan ajustes. 'unsafe_*' no es un ajuste: son cuatro claves. max_physics_steps_per_frame=8, solver_iterations=16 y gravedad 980 ya son los valores por defecto. physics_engine queda en DEFAULT (la doc avisa de que puede cambiar). Falta physics_jitter_fix=0, recomendado por la doc para juegos en red. solver_iterations no afecta a Rapier. Con 120 ticks/s y un panel de 144/165 Hz, habitual en portátiles con RTX 4050, habrá tirones sin interpolación.

- **Evidencia:** ProjectSettings.xml 4.7: physics/2d/physics_engine default 'DEFAULT'; physics/common/physics_jitter_fix default 0.5 ('For 0 or less... recommended for network games'); debug/gdscript/warnings/{untyped_declaration, unsafe_property_access, unsafe_method_access, unsafe_cast, unsafe_call_argument} default 0; directory_rules default {res://addons: 0}, así que GUT queda excluido. Rapier: physics/rapier/solver/num_iterations default 4; en el código fuente la clave es max_ccd_substeps (default 2) aunque la web dice max_ccd_sub_steps (default 1).
- **Arreglo:** Pegar el bloque 'project.godot (físicas y avisos)'. En Fase 0 el harness loguea DisplayServer.screen_get_refresh_rate(); si no es 60 ni 120, activar physics/common/physics_interpolation=true antes de afinar la sensación en Fase 1 (los Line2D hijos de cada cuerpo ya se interpolan; llamar reset_physics_interpolation() al instanciar). Para B: leer los nombres reales de physics/rapier/* en el editor tras instalar, y dejar length_unit_2d=100.

### [minor] 5.3 y sección 8: tope de velocidad, CCD, materiales, geometría

El tope de 2500-3000 px/s solo aparece en la tabla de riesgos, sin decir dónde ni cómo; recortar cuerpo a cuerpo rompe la traslación rígida y estira joints. No hay CCD en la cadera, que es el cuerpo de referencia. No se definen PhysicsMaterial ni amortiguación por cuerpo, y la fricción por defecto 1.0 frena en seco los lanzamientos rasantes. Tampoco hay grosor mínimo de colisionadores del mundo.

- **Evidencia:** Fricción combinada = min(A,B), rebote = suma (godot_body_pair_2d.cpp L243-249). La doc avisa de que la amortiguación depende del tick rate. A 2600 px/s son 21.7 px por tick frente a radios de 4-6 px.
- **Arreglo:** V_MAX = 2600 px/s recortado en el origen (velocidad de lanzamiento); red de seguridad en segment.gd con _integrate_forces: state.linear_velocity = state.linear_velocity.limit_length(3250) y state.angular_velocity = clampf(state.angular_velocity, -40.0, 40.0). continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY en los 11 cuerpos. physics_material_override: friction 0.4 en torso y brazos, 0.9 en pantorrillas, bounce 0. Regla de niveles: todo colisionador sólido >= 48 px de grosor y suelos como una sola forma larga (sin costuras donde tropiecen las extremidades). El tick rate queda fijado en 120 antes de afinar y no se cambia.

### [minor] 5.3 Jerarquía (raíz que nunca se mueve)

Como la raíz Stickman no se mueve, stickman.global_position queda para siempre en el punto de aparición. Cámara, zona de muerte, anillo de cooldown 'sobre el jugador', etiquetas y spawner fallarán si lo usan. La regla contra las regresiones de 4.7 tampoco menciona los ancestros por encima del stickman (nodo del nivel, game.tscn).

- **Evidencia:** Borrador 5.3 e investigación (#120671: un ancestro que cambia de transform en _process congela los RigidBody2D).
- **Arreglo:** Añadir a 5.3: API pública get_center() -> Vector2 (posición de la cadera), get_velocity() (velocidad del centro de masas) e is_grounded(); prohibido leer la posición de la raíz. Los elementos que siguen al jugador son nodos top_level recolocados con get_center(), nunca hijos de un cuerpo (rotarían con él). Regla en CLAUDE.md: ningún ancestro de un stickman cambia transform o scale tras _ready; el temblor de cámara va solo en Camera2D.offset.

### [minor] Sección 8 y Fase 9: pausa y escala de tiempo

No hay regla de pausa. PROCESS_MODE_DISABLED sobre un ragdoll puede desconectar joints y time_scale=0 rompe los cuerpos cinemáticos; la investigación llegaba a sugerir time_scale=0 como alternativa de pausa.

- **Evidencia:** SceneTree.set_pause llama a PhysicsServer2D.set_active(!paused) (scene_tree.cpp 4.7 L1126-1140). Issue #63814 abierto. Doc de Engine.time_scale: se recomienda mantenerlo por encima de 0.
- **Arreglo:** Regla: en offline se pausa solo con get_tree().paused = true; nunca PROCESS_MODE_DISABLED en un stickman vivo ni Engine.time_scale = 0. En online no hay pausa: el menú se superpone sin detener la simulación. Añadir T8 al spike.

### [minor] Fase 1: tamaño de la fase y comando de 5.8

La Fase 1 junta ragdoll, PD, equilibrio, marcha, salto, estrés de knockback y spike A/B en un solo commit, contra la regla de fases cortas. El ejemplo de 5.8 usa --quit-after 600 (5 s a 120 Hz) pero el criterio pide 10 s de pie.

- **Evidencia:** main.cpp: --quit-after cuenta iteraciones; con --fixed-fps 120 hay un tick de física por iteración.
- **Arreglo:** Dividir: 1a 'ragdoll pasivo + arnés de medición' (T0, medidor de separación de anclas, medidor de tiempo por tick, caída desde 300 px sin explotar); 1b 'PD + de pie' (T1); 1c 'correr y saltar' (T2, T3); 1d 'estrés + compatibilidad A/B + decisión' (T4-T12). Un commit por subfase. Cada escenario termina solo con get_tree().quit(código) al cumplir sus ticks, y --quit-after queda como tope de seguridad a 3 veces la duración esperada.

### [minor] 4.1 Rapier: momento de instalación y peso en git

Rapier figura como instalado en 'Fase 0 y 1' y luego 'se queda o se borra'. Si se commitea para el spike y pierde, sus ~49 MB de binarios multiplataforma quedan en el historial de la única rama. Si está en addons/ durante las corridas A, la extensión se carga igualmente.

- **Evidencia:** El .gdextension de Rapier lista bibliotecas de macOS, Linux, Android y Windows; la ficha indica 48.7 MB. Regla del borrador: una sola rama.
- **Arreglo:** Instalar Rapier solo en la subfase 1d, con addons/godot-rapier2d/ en .gitignore mientras dure el spike. Si gana: commitear únicamente el DLL de Windows x86_64 más el .gdextension recortado a esas entradas. Si pierde: borrar la carpeta con Godot cerrado (el DLL queda bloqueado mientras corre) y volver a ejecutar --import.

## Bloques propuestos

### Tabla de capas corregida (sustituye a 5.4)

Regla: Godot Physics evalúa por lado (A reacciona a B si A.mask contiene B.layer); Rapier evalúa por par (colisionan si cualquiera enmascara al otro). Para obtener lo mismo en ambos: lo estático o solo-detectado lleva mask=0; solo el lado activo lleva mask; los pares dinámico-dinámico se enmascaran mutuamente o ninguno. Constantes en src/physics_layers.gd; v1 usa PLAYERS_COLLIDE := false.

| N | Nombre | Nodo | collision_layer | collision_mask | Notas |
|---|---|---|---|---|---|
| 1 | world_solid | StaticBody2D | 1 | 0 | suelo y paredes, grosor >= 48 px |
| 2 | world_oneway | StaticBody2D | 2 | 0 | sin one_way_collision; se atraviesa quitando el bit 2 de la mask del ragdoll |
| 3-6 | body_p1..p4 (dueño, dinámico) | 11 RigidBody2D | 2+slot | 1, 2 (más los otros body_p* solo si PLAYERS_COLLIDE) | nunca su propio bit: sin auto-colisión |
| 3-6 | body_p1..p4 (títere remoto) | 11 RigidBody2D con freeze, FREEZE_MODE_STATIC | 2+slot | 0 | sin PinJoint2D |
| 7 | weapon_loose | RigidBody2D (dinámico en host, congelado en cliente) | 7 | host: 1, 2; cliente: 0 | arma en mano = sin cuerpo físico (nodo visual hijo del antebrazo); soltar o lanzar instancia un cuerpo nuevo |
| 8 | projectile | RigidBody2D (host), CCD_MODE_CAST_SHAPE | 8 | 1 (granada: 1, 2) | las balas rápidas son raycast |
| 9 | hitbox | Area2D | 9 | 10 | monitoring y monitorable activos; lleva owner_slot y attack_id |
| 10 | hurtbox | 3 Area2D (cabeza, pecho, cadera) | 10 | 0 | monitoring=false, monitorable=true; nunca se desactiva (la invencibilidad es un flag) |
| 11 | pickup_zone | Area2D en el arma suelta | 11 | 10 | monitoring solo en el host |
| 12 | hazard | Area2D, grosor >= 48 px | 12 | 10 | solo host |
| 13 | reflector (parry, burbuja) | Area2D | 13 | 9 | detecta hitbox de proyectiles y cambia su owner_slot |
| - | zona de muerte | sin física | - | - | blast_rect.has_point(get_center()) cada tick en el dueño |

Consultas: cast de suelo mask = 1|2. Hitscan: PhysicsRayQueryParameters2D con collision_mask = 1|10, collide_with_areas=true, exclude = RID de las hurtbox propias. Arma lanzada: cuerpo con mask 1|2 más hitbox con owner_slot del lanzador, que no puede golpearle durante 0.25 s.

### Especificación del stickman (geometría, inercias y PD)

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

### Tabla de poses inicial (pose_library.gd)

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

### Knockback y constantes derivadas (sustituye las viñetas de knockback de 5.5)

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

Hitstun sin cambios: clamp(KB*0.4/60, 0.1, 0.9) s. Con KB 150 se satura en 0.9 s y la víctima sigue en el aire (el vuelo dura ~1.4 s), así que 'se levanta en <= 3 s' se mide desde el primer contacto con el suelo posterior al fin del hitstun.

### Matriz del spike A/B (Fase 1d)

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

### project.godot (físicas y avisos) para Fase 0

```ini
[physics]
common/physics_ticks_per_second=120
common/max_physics_steps_per_frame=8
common/physics_jitter_fix=0.0
common/physics_interpolation=false
2d/physics_engine="GodotPhysics2D"
2d/default_gravity=980.0
2d/solver/solver_iterations=16

[debug]
gdscript/warnings/untyped_declaration=2
gdscript/warnings/unsafe_property_access=1
gdscript/warnings/unsafe_method_access=1
gdscript/warnings/unsafe_cast=1
gdscript/warnings/unsafe_call_argument=1

[layer_names]
2d_physics/layer_1="world_solid"
2d_physics/layer_2="world_oneway"
2d_physics/layer_3="body_p1"
2d_physics/layer_4="body_p2"
2d_physics/layer_5="body_p3"
2d_physics/layer_6="body_p4"
2d_physics/layer_7="weapon_loose"
2d_physics/layer_8="projectile"
2d_physics/layer_9="hitbox"
2d_physics/layer_10="hurtbox"
2d_physics/layer_11="pickup_zone"
2d_physics/layer_12="hazard"
2d_physics/layer_13="reflector"
```
Notas: physics_interpolation pasa a true si el panel no es de 60 o 120 Hz (decidir en Fase 0 con DisplayServer.screen_get_refresh_rate()). Valores de aviso: 0 ignorar, 1 warning, 2 error. res://addons queda excluido por defecto mediante debug/gdscript/warnings/directory_rules. Para el brazo B, tools/physics_b.cfg copiado a res://override.cfg: `[physics]` + `2d/physics_engine="Rapier2D"`.

### Riesgos de físicas a añadir a la sección 8

| Riesgo | Mitigación |
|---|---|
| El spike compara Godot Physics consigo mismo (caída silenciosa al motor por defecto) | T0 con sonda asimétrica y --expect-engine; ejecutar --import antes del brazo B |
| Medidas de rendimiento falsas (monitor a 0 en corridas cortas) | Reloj de pared por tick en debug_harness, 3600 ticks o más |
| PD inestable al plegar extremidades o al sumar el resorte de límite | I_eff con masas puntuales; assert S <= 2.0 y <= 3.0 por articulación; límite solo resorte |
| El títere remoto empuja o lanza al ragdoll local | PLAYERS_COLLIDE=false; títeres FREEZE_MODE_STATIC con mask 0 y sin joints |
| Engine.time_scale = 0, o hit-stop con cuerpos cinemáticos (división por el paso) | time_scale nunca por debajo de 0.05; títeres estáticos |
| El ragdoll queda a horcajadas en plataformas atravesables | Sin one_way_collision; capa world_oneway y regla 'todo el cuerpo por encima' |
| Un jugador invencible no muere al caer; zonas finas no detectan a alta velocidad | Blast por Rect2 en script; hurtbox siempre activa; áreas >= 48 px |
| Retocar la gravedad cambia todos los % de KO y la altura de salto | LAUNCH_K = 7.2*sqrt(g/980) y jump_v0 = sqrt(2*g*h) como constantes derivadas |
| Código que usa la posición de la raíz del stickman (cámara, UI, spawner) | get_center(); regla en CLAUDE.md |
| Un ancestro del stickman se mueve (temblor aplicado al mundo, transiciones de nivel) | Temblor solo en Camera2D.offset; ningún ancestro cambia transform tras _ready |
| Cambiar el tick rate a mitad de proyecto (la amortiguación depende del tick) | 120 Hz fijado en Fase 0; no se toca después de la Fase 1 |

## Comprobado y correcto

- RigidBody2D en 4.7 (doc/classes/RigidBody2D.xml): freeze, freeze_mode con FREEZE_MODE_STATIC=0 y FREEZE_MODE_KINEMATIC=1, continuous_cd con CCD_MODE_DISABLED/CAST_RAY/CAST_SHAPE, can_sleep, inertia (0 = automática), apply_central_impulse(impulse), apply_torque, apply_torque_impulse, custom_integrator, contact_monitor y max_contacts_reported existen con esos nombres. La constante completa es RigidBody2D.CCD_MODE_CAST_RAY.
- PinJoint2D en 4.7: angular_limit_enabled, angular_limit_lower, angular_limit_upper, motor_enabled, motor_target_velocity, softness. Joint2D: bias, disable_collision (por defecto true), node_a, node_b.
- ShapeCast2D existe en 4.7: target_position (por defecto (0,50), local al nodo), collision_mask=1, exclude_parent=true, collide_with_areas=false, add_exception(), force_shapecast_update(), get_closest_collision_safe_fraction().
- Claves reales de ProjectSettings en 4.7: physics/common/physics_ticks_per_second (60), physics/common/max_physics_steps_per_frame (8), physics/2d/solver/solver_iterations (16), physics/2d/default_gravity (980), physics/common/physics_interpolation (false), physics/2d/physics_engine (por defecto 'DEFAULT', equivalente a 'GodotPhysics2D'). Tres de los valores del borrador ya son los de fábrica.
- Avisos de GDScript en 4.7: debug/gdscript/warnings/untyped_declaration existe (0/1/2). La familia unsafe son cuatro claves con valor por defecto 0 (unsafe_property_access, unsafe_method_access, unsafe_cast, unsafe_call_argument) más unsafe_void_return (1). res://addons queda excluido por defecto vía directory_rules.
- Inercia real en GDScript: la doc de RigidBody2D.inertia da literalmente 1.0 / PhysicsServer2D.body_get_direct_state(body.get_rid()).inverse_inertia. En el código de Godot Physics, body_get_param(rid, BODY_PARAM_INERTIA) devuelve la inercia calculada, y la cápsula se calcula como m*((2r)^2+h^2)/12.
- Orden del bucle principal en 4.7 (main.cpp L4991-5041): flush_queries, luego _physics_process de los scripts, luego PhysicsServer2D.step. Aplicar apply_torque y apply_central_force desde _physics_process es válido y se consume en ese mismo paso. El paso se multiplica por Engine.time_scale.
- Semántica de colisión: Godot Physics 2D es direccional (A solo reacciona a B si A.mask contiene B.layer); Rapier usa (A.layer & B.mask) != 0 || (B.layer & A.mask) != 0, según su README.
- No tener en la máscara la capa propia elimina la auto-colisión entre los 11 segmentos en ambos motores.
- Aritmética del borrador: 150 * 7.2 = 1080 px/s; la fórmula de KB coincide con la de la investigación (56.4 con p=10 y 148.8 con p=120 para d=10, bkb=30, kbg=100, w=100); 11 cuerpos en árbol dan 10 joints; ratio de masas máximo 2.5/0.5 = 5:1.
- Salto de 120 px con g=980 es físicamente coherente: v0 = 485 px/s y 0.99 s de vuelo.
- Las frecuencias del borrador (4-6 Hz extremidades, 6-9 Hz torso, zeta 0.8-1.0) están dentro del límite teórico de estabilidad a 120 Hz (15.8 Hz con zeta=1) siempre que la inercia usada sea la efectiva real.
- El techo normalized_max_linear_velocity de Rapier no recorta este juego: por defecto vale 400 y se escala por length_unit (100 px en 2D), es decir 40000 px/s frente a un tope de 2600-3000 px/s. Solo importaría si se bajara length_unit_2d por debajo de ~7.5 (fuente: integration_parameters.rs de rapier, rama master, y rapier_project_settings.rs del addon).
- Rapier 0.36.0: el .gdextension declara compatibility_minimum = 4.7 e incluye DLL de Windows x86_64; el motor se selecciona con el nombre 'Rapier2D'; RapierPinJoint2D expone motor_position_enabled, motor_position_target_angle, motor_position_stiffness y motor_position_damping.
- Pausa: SceneTree.set_pause desactiva el servidor de física completo con PhysicsServer2D.set_active(false); no retira cuerpos uno a uno.
- Un cuerpo congelado en modo KINEMATIC recibe velocidad implícita (desplazamiento/paso, con el ángulo envuelto correctamente) y empuja a los dinámicos; en modo STATIC no.
- angle_difference(), wrapf(), Performance.TIME_PHYSICS_PROCESS, Node.reset_physics_interpolation(), PhysicsRayQueryParameters2D.collide_with_areas y exclude, CollisionShape2D.one_way_collision_direction y res://override.cfg existen en la doc de 4.7.
- Flags de CLI usados para medir (--headless, --fixed-fps, --quit-after, --log-file, --import) existen en main.cpp de 4.7; no existe un flag --physics-engine.

## No verificado

- No ejecuté Godot ni Rapier (solo lectura): todos los números de estabilidad, inercias, trayectorias y umbrales son cálculo analítico y deben confirmarse en el spike.
- Si Rapier 0.36.0 implementa correctamente en 2D: señales de Area2D con monitoring/monitorable, excepciones de colisión, one_way_collision, los dos modos de freeze, set_active(false) al pausar y el mapeo de continuous_cd. La página de progreso marca 'Area: Not implemented in Rapier Lib' pero el addon trae rapier_area_2d.gd y arreglos recientes de área; de ahí T7, T8 y T10.
- Issue #120671 de Godot: confirmé que está abierto, sin milestone ni PR, pero no pude leer los comentarios del mantenedor con las causas y workarounds que cita la investigación. No sé si afecta a un RigidBody2D congelado cuyo propio transform se escribe cada tick (el caso del títere); T10 lo cubre.
- Issue #122480: abierto, milestone 4.8, PR #122553 sin fusionar. El caso reportado es CharacterBody2D + RigidBody2D; no hay confirmación de que las cadenas RigidBody2D-RigidBody2D bajo raíz fija estén libres del fallo.
- Issue #63814 (despausar desconecta un PinJoint2D): abierto, reportado en 4.0 alpha con PROCESS_MODE_DISABLED; no sé si se reproduce en 4.7.2.
- Qué devuelve PhysicsServer2D.get_class() cuando el servidor activo es Rapier (por eso propongo la sonda asimétrica como comprobación principal).
- Rango máximo de physics/2d/solver/solver_iterations (la investigación dice 32; el XML de la doc no lo indica).
- Que una corrida headless con --fixed-fps vaya sin límite de velocidad real (lo asumo al decir que 1200 ticks pueden durar menos de 1 s).
- Bugs abiertos de Rapier citados por la investigación (#610, #640, #630, #529): no los reabrí porque la API de GitHub devolvió límite de peticiones.
- Si en el Stick Fight original los cuerpos de los jugadores chocan entre sí y con qué valores; PLAYERS_COLLIDE=false es una recomendación de robustez para el online, no una réplica del original.
- La regla de combinación de fricción y la fórmula de amortiguación de Rapier frente a las de Godot (min y multiplicativa por tick): puede hacer que los mismos parámetros se sientan distintos en B.
- La discrepancia de nombres y valores por defecto de Rapier entre su web y su código (max_ccd_sub_steps con default 1 frente a max_ccd_substeps con default 2): hay que leer los nombres reales en el editor tras instalar.


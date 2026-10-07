# Investigacion: Ragdoll activo 2D y fisicas en Godot 4.7

> Material de apoyo generado el 2026-10-07 por agentes de investigacion. **Si contradice `docs/PLAN.md`, manda `docs/PLAN.md`.**
> Nada de esto se ejecuto en Godot: los datos marcados como no verificados se comprueban en la sub-fase que los usa.

## Resumen

Area: ragdoll activo 2D + motor de fisicas en Godot 4.7.2 (investigado el 2026-10-07, solo lectura, nada instalado).
1) No existe un nodo "active ragdoll 2D" en Godot ni un clon open source de Stick Fight en Godot 4 con ragdoll activo 2D que sirva de base directa; hay que construirlo a mano: RigidBody2D por segmento + PinJoint2D + control PD por torque en script. Los recursos 2D son escasos (confirmado en el foro oficial, hilo de jun-jul 2026).
2) Landfall (Stick Fight/TABS) NO equilibra con fisica "realista": usa componentes que aplican fuerzas externas "trampa": torque en piernas segun curvas de animacion, un Standing Handler que empuja torso y cabeza hacia arriba segun la distancia cabeza-suelo, un Step Handler y un Balance que mueve los pies bajo el centro de masa. Ese es el modelo a portar.
3) Trampa grande de Godot Physics 2D: los limites angulares y el motor de PinJoint2D estan defectuosos (issues #91691, #88481, #87513 abiertos; el PR de arreglo #120623 sigue sin fusionar, milestone 4.x). En el codigo fuente 4.7 el angulo del limite se calcula con las POSICIONES de los origenes de los cuerpos, no con su rotacion relativa. Conclusion: no depender de angular_limit_enabled/motor_enabled con el motor por defecto; hacer limites blandos y musculos por script, o usar Rapier.
4) Godot 4.7 trajo 2 regresiones de RigidBody2D aun abiertas en 4.7.2: #120671 (cuerpos se congelan si se modifica el transform de un nodo padre en _process; causada por PR #118080) y #122480 (stutter con padre movil; milestone 4.8, PR #122553 abierto). 4.7.1 y 4.7.2 no listan arreglos de fisicas. Se evitan con jerarquia correcta (cuerpos hermanos bajo un Node2D que nunca se mueve, o top_level).
5) Alternativa de motor: godot-rapier-physics (appsinacup) v0.36.0 del 2026-10-02, MIT, compatibility_minimum 4.7, drop-in (Project Settings > Physics > 2D > Physics Engine = Rapier2D). Su RapierPinJoint2D expone motor de POSICION (target_angle + stiffness + damping) = musculo PD nativo. godot-box2d esta archivado desde 2024-06-29 (Godot 4.2): descartado.
6) PhysicalBone2D/SkeletonModification2DPhysicalBones: el segundo sigue marcado experimental en docs 4.7 y hay issue abierto #78367 "PhysicalBone2D does not work"; no aportan nada a un stickman dibujado con lineas. Ir con RigidBody2D manual.
7) Ajustes: 120 ticks/s (docs oficiales recomiendan multiplos de 60 contra tunneling/inestabilidad), CCD en extremidades y proyectiles, solver_iterations 16 por defecto (max 32), interpolacion de fisicas 2D disponible (server-side) pero get_global_transform_interpolated() es solo 3D.
8) Dibujo: Line2D (width, begin/end_cap_mode ROUND, joint_mode ROUND) o _draw; glow con HDR 2D + WorldEnvironment.
No confirmado: clases internas/2D-vs-3D del Stick Fight original, valores "tipicos" publicados de masas/ganancias (doy valores de partida propios marcados como low), y la estabilidad real de Rapier 0.36.0 con un ragdoll en 4.7.2 (hay que probarlo en un spike).

## Recomendaciones

### Tecnica base del personaje

- **Recomendado:** RigidBody2D manual por segmento + PinJoint2D + un script controlador (StickmanController) que calcula torques PD hacia una pose objetivo; nada de PhysicalBone2D / Skeleton2D / SkeletonModification2DPhysicalBones.
- **Por que:** SkeletonModification2DPhysicalBones sigue experimental en 4.7, hay issue abierto #78367 'PhysicalBone2D does not work', y PhysicalBone2D igualmente obliga a crear los joints a mano. Un stickman de lineas no necesita Skeleton2D. El unico ejemplo Godot 4 funcional encontrado (Ragdoll_Human_Being, MIT) usa RigidBody2D directo.
- **Alternativas:** Skeleton2D + PhysicalBone2D (solo ragdoll pasivo, experimental); CharacterBody2D con animacion y ragdoll solo al morir (mas facil pero pierde la esencia de Stick Fight).

### Motor de fisicas 2D

- **Recomendado:** Hacer un spike A/B en el primer hito con la MISMA escena de stickman: (A) GodotPhysics2D por defecto con musculos y limites por script, y (B) Rapier 2D v0.36.0 (addons/godot-rapier2d, Physics Engine = Rapier2D). Escribir el controlador agnostico del motor (torques por script, sin nodos Rapier*) y decidir con una prueba de estres: 4 stickmen, knockback fuerte, 120 Hz. Si en A los joints se estiran/vibran, quedarse con B y opcionalmente migrar los musculos a RapierPinJoint2D.motor_position_*.
- **Por que:** Godot Physics 2D tiene limites/motor de PinJoint2D rotos (#91691, #88481, #87513; arreglo #120623 sin fusionar), pero con PD por script puede bastar y evita dependencia. Rapier esta activo (release hace 5 dias), es MIT, declara compatibility_minimum 4.7, es drop-in y ofrece motor de posicion nativo; pero su estabilidad concreta con ragdolls en 4.7.2 no esta verificada y la ficha del Asset Store marca v0.35.2 como 'unstable'. Cambiar de motor es un solo ajuste de proyecto, asi que el spike es barato.
- **Alternativas:** Ir directo con Rapier (menos trabajo en limites, mas dependencia de addon de ~49 MB); godot-box2d (descartado: archivado 2024-06-29, Godot 4.2).

### Limites angulares de articulaciones

- **Recomendado:** No usar PinJoint2D.angular_limit_enabled ni motor_enabled con GodotPhysics2D. Implementar limites blandos por script: calcular angulo relativo hijo-padre con wrapf(hijo.rotation - padre.rotation - rest, -PI, PI); si sale del rango [min,max] aplicar torque resorte-amortiguador fuerte (Kp_limite ~ 3-5x el del musculo) al hijo y el opuesto al padre; y ademas recortar (clamp) los angulos de la pose objetivo al rango.
- **Por que:** El codigo fuente 4.7 calcula el limite con posiciones de origenes, no con rotacion relativa, y los issues llevan abiertos desde 2024. Los limites por script funcionan igual en ambos motores.
- **Alternativas:** Con Rapier: probar angular_limit_* nativo en el spike (no verificado); esperar a que #120623 entre en 4.8/4.9.

### Modelo de equilibrio y locomocion

- **Recomendado:** Portar el modelo Landfall: (1) StandingHandler: raycast/shapecast desde la cadera hacia abajo; fuerza vertical resorte-amortiguador hacia la altura objetivo, solo empuja hacia arriba y solo con suelo detectado; (2) torque PD de 'erguido' en pecho/cadera hacia angulo 0 +- inclinacion segun direccion; (3) piernas con pose objetivo ciclica dependiente de la velocidad (Step/walk cycle); (4) Balance opcional: desplazar el objetivo de los pies bajo el centro de masa; (5) variable global fuerza_muscular 0..1 que escala todo (0 = ragdoll desplomado para hitstun/KO).
- **Por que:** Es lo documentado por Landfall para TABS/Stick Fight (Standing Handler con fuerza hacia arriba en torso y cabeza segun distancia cabeza-suelo, torque de piernas por curvas, balance de pies). El equilibrio 'real' solo por torques internos es un problema de investigacion y no es lo que hace el juego original.
- **Alternativas:** Fijar angular_velocity directamente (como Ragdoll_Human_Being): mas estable y simple, menos reactivo a golpes; se puede mezclar via lerp con el estado fisico.

### Donde aplicar fuerzas: _physics_process vs _integrate_forces

- **Recomendado:** Un unico script controlador en la raiz del stickman que en _physics_process(delta) lee rotaciones/velocidades de todos los segmentos y llama apply_torque / apply_central_force / apply_impulse sobre cada RigidBody2D. Reservar _integrate_forces(state) por cuerpo solo para: limitar velocidad (state.linear_velocity.limit_length), leer contactos, y cualquier escritura directa de transform/velocidad.
- **Por que:** La doc indica que apply_torque/apply_force son time-dependent y se llaman cada tick de fisica (valido desde _physics_process), mientras que modificar transform o linear_velocity debe hacerse en _integrate_forces. Un controlador central simplifica el PD en espacio de articulacion (necesita padre e hijo a la vez).
- **Alternativas:** Todo en _integrate_forces de cada segmento (acceso a state.inverse_inertia y state.step, pero logica repartida en 11 scripts).

### Ajustes de proyecto de fisicas

- **Recomendado:** physics/common/physics_ticks_per_second=120; max_physics_steps_per_frame=8 (subir a 16 si se observan saltos con FPS bajos); physics/2d/solver/solver_iterations=16 inicial, 24-32 si se estiran joints; physics/2d/default_gravity=980 inicial (tunear 980-1400); default_linear_damp=0.1 y default_angular_damp=1.0 (defaults) con angular_damp propio en extremidades; continuous_cd=CCD_MODE_CAST_RAY en cabeza/pecho/manos/pies y CCD_MODE_CAST_SHAPE en proyectiles; can_sleep=false en segmentos; tope de velocidad por script ~2500-3000 px/s; plataformas con colision >=32 px de grosor; physics_interpolation: empezar en false (a 120 Hz) y activarlo solo si se ve stutter en monitores >120 Hz, dibujando cada segmento como hijo de su cuerpo.
- **Por que:** La doc oficial recomienda multiplos de 60 (120/180/240), CCD y formas estaticas gruesas contra tunneling e inestabilidad; 120 Hz ademas duplica el margen de estabilidad del PD explicito. Dos proyectos Godot de ragdoll recientes usan 120 Hz + CCD.
- **Alternativas:** 60 Hz con interpolacion (mas barato, pero ganancias PD limitadas a ~5 Hz y mas tunneling); 240 Hz (mas estable, 4x coste de fisica).

### Jerarquia de escena y respawn (por regresiones 4.7)

- **Recomendado:** Stickman.tscn = Node2D raiz (script controlador) que NUNCA cambia su transform tras instanciarse; todos los RigidBody2D y PinJoint2D como hijos directos (hermanos entre si, no anidados cuerpo dentro de cuerpo). No mover ni escalar ningun ancestro de los cuerpos en _process. Posicionar la raiz ANTES de add_child. Respawn/teletransporte = queue_free() del stickman e instanciar uno nuevo ya posicionado. Camara: Camera2D independiente que sigue el promedio de posiciones.
- **Por que:** Evita los issues abiertos #120671 (padre modificado en _process congela RigidBody2D, regresion de PR #118080) y #122480 (stutter con padre movil), y el problema clasico de joints que explotan si se anade al arbol antes de posicionar. Reinstanciar evita tener que mover 11 cuerpos de forma coherente.
- **Alternativas:** top_level=true en cada RigidBody2D (workaround citado por el mantenedor); mover todos los cuerpos en el mismo tick con PhysicsServer2D.body_set_state + reset_physics_interpolation().

### Version de Godot

- **Recomendado:** Seguir con Godot 4.7.2-stable (ya descargado) aplicando la jerarquia anterior; tener 4.6.3-stable como plan B si en el spike aparecen congelamientos o stutter no evitables. No usar 4.8-dev.
- **Por que:** Las dos regresiones de 4.7 afectan a casos con padre en movimiento, evitables por diseno; Rapier 0.36.0 exige 4.7 como minimo, asi que bajar a 4.6.3 implicaria usar Rapier 0.8.34 (ultima listada para 4.6).
- **Alternativas:** 4.6.3-stable + Rapier 0.8.34 (Asset Library vieja); esperar 4.8 estable (PR #122553 con milestone 4.8).

### Voltear izquierda/derecha

- **Recomendado:** Nunca usar scale negativo en cuerpos ni en su raiz. Guardar facing = +1/-1 y espejar la pose objetivo (cada angulo objetivo * facing, rangos de limites espejados); las armas se espejan solo en su nodo visual y en el punto/angulo de agarre.
- **Por que:** La doc oficial advierte que cuerpos/formas escalados no colisionan bien y que la escala X negativa en 2D se descompone en escala Y negativa + rotacion de 180 grados; un stickman de lineas es simetrico.
- **Alternativas:** Dos escenas espejadas (innecesario).

### Render del stickman

- **Recomendado:** Un Line2D hijo por segmento (2 puntos locales, width 6-10, begin_cap_mode=end_cap_mode=LINE_CAP_ROUND, antialiased=false, color del jugador) + circulo para la cabeza; glow con Rendering > Viewport > HDR 2D + WorldEnvironment (glow on) y colores con intensidad >1; trails con Line2D top_level + width_curve + gradient. Renderer Forward+ o Mobile.
- **Por que:** Al ser hijos de los cuerpos heredan la interpolacion 2D del servidor (en 2D no hay get_global_transform_interpolated). Los extremos redondos ocultan las uniones. Line2D antialiased no se batchea. Compatibility recorta opciones de glow.
- **Alternativas:** Un solo Node2D con _draw() y queue_redraw() cada frame (mas flexible para grosor variable/outline, sin interpolacion automatica); shader SDF de capsulas (mas trabajo).

## Hallazgos

### 1. Construccion - PinJoint2D API (Godot 4.7)

PinJoint2D en 4.7 tiene: angular_limit_enabled=false, angular_limit_lower=0.0, angular_limit_upper=0.0, motor_enabled=false, motor_target_velocity=0.0 (rad/s), softness=0.0. Hereda de Joint2D: bias=0.0 (si es 0 usa physics/2d/solver/default_constraint_bias), disable_collision=true (solo entre los DOS cuerpos unidos), node_a, node_b, get_rid().

El motor de PinJoint2D es de VELOCIDAD (no de posicion): no sirve por si solo para 'ir a una pose'; para eso hace falta PD por script o Rapier. disable_collision solo cubre el par A-B, asi que segmentos no adyacentes (mano vs muslo) siguen chocando salvo que se use capas/mascaras o add_collision_exception_with.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_pinjoint2d.html
- Confianza: high

### 1. Construccion - implementacion interna de PinJoint2D en Godot Physics 2D

En modules/godot_physics_2d/godot_joints_2d.cpp (rama 4.7) el limite angular de PinJoint2D se calcula a partir de las posiciones de los origenes de los cuerpos (initial_angle = A.origin.angle_to_point(B.origin); en pre_solve diff_vector = B.origin - A.origin rotado -initial_angle), no de la rotacion relativa de los cuerpos. El motor hace 'wr -= motor_target_velocity' y el impulso se limita con max_force*step. softness se suma a la diagonal de la matriz K.

Consecuencia practica: si el origen de un segmento coincide con el pivote, o el segmento es largo y gira sobre si mismo, el 'angulo' medido no representa el angulo de la articulacion. Explica los reportes de limites que 'no hacen nada' o giran erraticamente. El ancla se fija al crear el joint: anchor_A = A.inv_transform.xform(posicion_del_joint), por eso la posicion global del nodo PinJoint2D en el momento de crearse ES el pivote. Leido via resumen automatico del archivo fuente (no linea a linea por mi).

- Fuente: https://raw.githubusercontent.com/godotengine/godot/4.7/modules/godot_physics_2d/godot_joints_2d.cpp
- Confianza: medium

### 1/8. Bugs abiertos de PinJoint2D (limites y motor)

Los issues godotengine/godot #91691 ('2D physics pin joint angular limits do nothing', 2024-05-08), #88481 ('Angular Limit from Pinjoint2D causes to rotate Node B erratically', 2024-02-18) y #87513 ('PinJoint2D Motor has weird units') siguen abiertos. El PR #120623 'Fix PinJoint2D limits and motor' (creado 2026-06-25, actualizado 2026-08-13) esta abierto, sin fusionar, milestone 4.x; reemplaza a #104539 (abierto desde 2025-03-24).

El PR #120623 propone nueva formulacion (split-impulse, usar GodotJoint2D::max_force como torque maximo de limite y motor, limites invertidos, etc.). Al no estar fusionado no esta en 4.7.2. Por tanto en Godot Physics 2D de 4.7.2 no se debe confiar en angular_limit_* ni en motor_* para un ragdoll.

- Fuente: https://github.com/godotengine/godot/pull/120623
- Confianza: high

### 1. Construccion - RigidBody2D API relevante

RigidBody2D 4.7: mass=1.0, inertia=0.0 (auto desde las formas), gravity_scale=1.0, linear_damp=0.0 y angular_damp=0.0 con modo COMBINE (se suman al default del proyecto), can_sleep=true, continuous_cd=CCD_MODE_DISABLED(0) / CCD_MODE_CAST_RAY(1, mas rapido, menos preciso) / CCD_MODE_CAST_SHAPE(2, mas lento, mas preciso), contact_monitor=false, max_contacts_reported=0, custom_integrator=false, freeze_mode STATIC(0)/KINEMATIC(1).

apply_torque/apply_force/apply_central_force son 'time dependent' y deben llamarse en cada tick de fisica; apply_impulse/apply_central_impulse/apply_torque_impulse son instantaneos. Los metodos de torque requieren inercia (un CollisionShape2D hijo o inertia manual). Advertencia oficial: cambiar transform o linear_velocity muy seguido da comportamiento impredecible; usar _integrate_forces(state) para tocar el estado. _integrate_forces se llama antes de la integracion estandar; con custom_integrator=true se desactiva gravedad/damping estandar.

- Fuente: https://docs.godotengine.org/en/4.7/classes/class_rigidbody2d.html
- Confianza: high

### 1. Construccion - PhysicsDirectBodyState2D

Dentro de _integrate_forces(state) se dispone de state.transform, linear_velocity, angular_velocity (rad/s), inverse_inertia, inverse_mass, total_gravity, step, center_of_mass, y de apply_torque/apply_torque_impulse/apply_central_force/apply_impulse; get_contact_count() devuelve 0 salvo que el RigidBody2D tenga contact_monitor=true y max_contacts_reported>0.

Uso recomendado para el PD: I = 1.0/state.inverse_inertia para normalizar ganancias por inercia; dt = state.step. Para deteccion de 'pie en el suelo' por contactos: contact_monitor=true, max_contacts_reported=4 en pies y leer get_contact_local_normal(i).

- Fuente: https://docs.godotengine.org/en/4.7/classes/class_physicsdirectbodystate2d.html
- Confianza: high

### 1. Construccion - evitar auto-colision

PhysicsBody2D expone add_collision_exception_with(body: Node), remove_collision_exception_with(body) y get_collision_exceptions() -> Array[PhysicsBody2D].

Dos estrategias validas: (a) una capa de colision por jugador (p.ej. bits 2,3,4,5 para P1..P4; cada segmento con collision_layer = bit del jugador y collision_mask = mundo + armas + bits de los otros 3 jugadores, sin su propio bit) -> cero auto-colision sin excepciones; (b) misma capa para todos y add_collision_exception_with entre todos los pares de segmentos propios (11 cuerpos = 55 pares, en _ready). La (a) es mas barata y simple con maximo 4 jugadores. La eleccion (a) es recomendacion mia, no viene de la doc.

- Fuente: https://docs.godotengine.org/en/4.7/classes/class_physicsbody2d.html
- Confianza: high

### 1. Control PD por torque (formula)

El control PD de articulacion es tau = k*(theta_objetivo - theta) - gamma*omega (resorte + amortiguador); el amortiguamiento critico cumple gamma^2 = 4*k*m con m = momento de inercia sobre el eje.

Traducido a GDScript por segmento: err = wrapf(target - body.rotation, -PI, PI); I = 1.0/state.inverse_inertia; wn = TAU*f; Kp = I*wn*wn; Kd = 2.0*zeta*I*wn; torque = clampf(Kp*err - Kd*omega_rel, -max_torque, max_torque) * fuerza_muscular(0..1). Para PD en espacio de articulacion: target y omega relativos al padre y aplicar -torque al padre (accion-reaccion). Valores de partida propuestos por mi (NO de fuente): f = 4-6 Hz en brazos/piernas, 6-9 Hz torso erguido, zeta = 0.8-1.0. Criterio de estabilidad con integracion explicita (inferencia mia): mantener wn*dt <= ~0.5 -> a 120 Hz f <= ~9.5 Hz; a 60 Hz f <= ~4.8 Hz. Ojo: en unidades de pixeles la inercia es grande (capsula de 1 kg y 26 px: I ~ m*L^2/12 ~ 56) y Kp sale del orden de 5e4; es normal. La formula viene de papers de UC Davis vistos solo via extracto del buscador.

- Fuente: https://www.cs.ucdavis.edu/~neff/papers/MIG10_DynamicPoseControl.pdf
- Confianza: medium

### 1. Ejemplo real Godot 4 de equilibrio (valores)

El proyecto MIT Ragdoll_Human_Being (Godot 4.6, ultimo push 2026-07-31) mantiene el torso erguido en _physics_process con angular_velocity = angle_error * (balance_power * multiplicador), balance_power=40.0, inclinacion objetivo 0.12 rad caminando / 0.4 rad corriendo, y un RayCast2D hacia el suelo que aplica fuerza hacia arriba si la altura baja de standing_height=90.0 con stand_force=600.0; walk_speed=40, run_speed=60.

Las piernas (Player_Legs.gd) NO usan torque ni motor: asignan angular_velocity al muslo y la pantorrilla siguiendo un ciclo sin/cos con desfase por pierna (is_right_leg) y leg_speed_multiplier=0.16. Es control a nivel de velocidad (P puro): muy estable pero pisa la respuesta a colisiones; util como modo 'pose fuerte'. Scripts: scripts/Player_Torso.gd, Player_Legs.gd, Advanced_Legs.gd, Torso_Auto_Play.gd; escenas Human.tscn, Player.tscn.

- Fuente: https://github.com/bruno365oficial-hash/Ragdoll_Human_Being
- Confianza: medium

### 1. Deteccion de suelo

ShapeCast2D (4.7) barre una forma hasta target_position (default Vector2(0,50)), collision_mask=1, max_results=32, exclude_parent=true, collide_with_bodies=true, collide_with_areas=false; metodos is_colliding(), get_collision_count(), get_collision_point(i), get_collision_normal(i), get_collider(i), force_shapecast_update(), add_exception(node). Es mas caro que RayCast2D.

Para el stickman: un RayCast2D/ShapeCast2D (circulo r~6) hijo de un Node2D que sigue a la cadera pero SIN rotar (o lanzar la consulta por codigo con PhysicsDirectSpaceState2D), apuntando hacia abajo ~1.3x la altura de pie; collision_mask solo mundo/plataformas; add_exception para los segmentos propios. El dato de distancia alimenta la fuerza de 'standing'.

- Fuente: https://docs.godotengine.org/en/4.7/classes/class_shapecast2d.html
- Confianza: high

### 2. Como lo hace Landfall (Stick Fight / TABS)

Segun Game Developer (2018-10-15, entrevista a Wilhelm Nylund y Petter Henriksson), la animacion fisica de Landfall paso de un script monolitico PhysicsAnimation.cs (mantener erguido, chequear suelo, rotar piernas) a componentes: torque en piernas del ragdoll segun curvas de animacion (ciclo de caminar), Step Handler (detecta fin de paso e inicia otro), Standing Handler (mide distancia cabeza-suelo y aplica fuerza hacia arriba a torso y cabeza segun una curva) y Balance (fuerzas en piernas y pies para colocarlos bajo el centro de masa). Stick Fight reutiliza ese framework.

Cita de Nylund: el balance 'adds force to the legs and feet to try to keep them in position to help support the body' (si ambos pies quedan delante del centro de masa, uno debe ir atras). Unidades sin piernas (serpientes) reusan handlers de movimiento, gravedad y rotacion pero no el de standing. Idea a portar: el personaje se sostiene con fuerzas externas (no con torques internos realistas) y la 'muerte/aturdimiento' es simplemente apagar esos handlers.

- Fuente: https://www.gamedeveloper.com/design/how-landfall-games-finds-the-fun-in-physics-engines
- Confianza: high

### 2. Detalles internos de Stick Fight no confirmados

No pude confirmar con fuente primaria los nombres de clases internas de Stick Fight, si usa fisica 2D o 3D de Unity restringida a un plano, ni sus valores numericos; tampoco encontre charla/devlog especifico de Stick Fight sobre su ragdoll.

Nexus Mods y Medium devolvieron 403. Solo esta confirmado que fue lanzado el 2017-09-27 por Landfall West y que comparte el sistema de animacion procedural de TABS. Tratar cualquier detalle mas fino como desconocido.

- Fuente: https://en.wikipedia.org/wiki/Landfall_Games
- Confianza: low

### 2. Enfoque comunidad Unity 2D (para portar)

El enfoque habitual en Unity para un ragdoll activo 2D estilo Stick Fight es: partes separadas (cabeza, torso, extremidades) con Rigidbody2D + collider, unidas con HingeJoint2D con limites, y un script por parte que la rota hacia un angulo objetivo; el angulo objetivo se cambia en el tiempo (animator) para caminar.

El hilo de Unity Discussions describe la estructura pero no trae codigo; apunta a un tutorial de YouTube que no pude leer. Equivalente Godot: RigidBody2D + PinJoint2D + script PD. Otros disenos utiles: javimosch/machin-stickman-battle (raylib, sin licencia): 'muscle' que tira cada punto hacia una pose de guardia, la cadera solo se eleva a altura de pie mientras los pies estan en el suelo (en el aire cae), y al recibir golpe los musculos 'go slack' (aturdimiento) antes de recuperar; Josh-Prints/Equilibria (JS, sin licencia, push 2026-10-04): balance por torque, push recovery y reflejos de paso.

- Fuente: https://discussions.unity.com/t/active-ragdoll-2d/770915
- Confianza: medium

### 2. Escasez de recursos 2D en Godot

En el foro oficial de Godot (hilo 'Active Ragdolls in 2d', 20 jun - 1 jul 2026, Godot 4.6.3) se constata que casi todos los recursos de active ragdoll son 3D y no hay tutorial 2D de referencia; el video conocido 'Active Ragdoll / Physics Animations in Godot 4.0' (youtube 0MHY2TDeMLM) es 3D.

Un hilo 3D relacionado usa resortes de Hooke con linear stiffness 1200 / damping 40 y angular stiffness 4000 / damping 80 (3D, unidades en metros; no trasladable directo a pixeles).

- Fuente: https://forum.godotengine.org/t/active-ragdolls-in-2d/140330
- Confianza: high

### 3. PhysicalBone2D / Skeleton2D / SkeletonModification2DPhysicalBones

En docs 4.7 PhysicalBone2D (hereda de RigidBody2D; props auto_configure_joint=true, bone2d_index=-1, bone2d_nodepath, follow_bone_when_simulating=false, simulate_physics=false) no esta marcado experimental ni deprecado, pero SkeletonModification2DPhysicalBones SI esta marcado Experimental ('Physical bones may be changed in the future to perform the position update of Bone2D on their own, without needing this resource'). El issue #78367 'PhysicalBone2D does not work' (reportado en 4.0.3) sigue abierto, actualizado 2026-06-20.

PhysicalBone2D igualmente exige crear a mano los Joint2D hijos y solo sirve para ragdoll pasivo que deforma un Skeleton2D con sprites/mallas. Para un stickman de lineas no aporta nada y anade una capa experimental. Existe un ejemplo MIT con physical bones: YuriSizov/godot-ragdollie-2d (archivado 2026-01-18).

- Fuente: https://docs.godotengine.org/en/stable/classes/class_skeletonmodification2dphysicalbones.html
- Confianza: high

### 4. Rapier 2D - release y compatibilidad con Godot 4.7

godot-rapier-physics (appsinacup) publico v0.36.0 el 2026-10-02 (antes: v0.35.4 2026-09-08, v0.35.3 2026-08-30, v0.35.2 2026-08-10, v0.35.0 2026-08-08, v0.8.40 2026-07-29). Licencia MIT. El archivo bin2d/addons/godot-rapier2d/godot-rapier2d.gdextension en main declara compatibility_minimum 4.7 y la doc dice 'Godot version 4.7 or above'. El changelog marca v0.8.36 como 'Update to Godot 4.7'.

Assets de release desde v0.35.0: godot-rapier-2d-single.zip, godot-rapier-3d-single.zip, static-rapier-2d-single.zip, static-rapier-3d-single.zip (ya no hay variantes separadas enhanced-determinism / simd-parallel como en 0.8.x). Incluye binarios Windows x86_64. Builds double precision hay que compilarlos a mano. En el Asset Store nuevo (store.godotengine.org) la ficha 'Rapier Physics 2D - Parallel SIMD Solver and Cross Platform Determinism' lista v0.35.2 marcada 'unstable', actualizada 2026-09-20, gratis, MIT, 48.70 MB; la Asset Library vieja se quedo en 0.8.34 para Godot 4.6.

- Fuente: https://github.com/appsinacup/godot-rapier-physics/releases
- Confianza: high

### 4. Rapier 2D - instalacion y activacion

Instalacion: (a) pestana 'Asset Store' del editor 4.7 buscando 'Rapier', o (b) bajar godot-rapier-2d-single.zip del release de GitHub y copiar solo la carpeta addons/ dentro del proyecto (queda addons/godot-rapier2d/). Activacion: Project Settings > (Advanced Settings) > Physics > 2D > Physics Engine = 'Rapier2D' y reiniciar el editor.

Es un reemplazo drop-in del PhysicsServer2D: las escenas con RigidBody2D/PinJoint2D no cambian. Para web export requiere 'Extension Support' y 'Thread Support'. Limitaciones declaradas en README: builds double manuales; sin colisiones asimetricas (A choca con B pero B no con A) -> las capas/mascaras deben ser simetricas; intersect_point 2D ignora cuerpos con input_pickable off.

- Fuente: https://godot.rapier.rs/docs/intro
- Confianza: high

### 4. Rapier 2D - joints, limites y motores

Rapier implementa PinJoint2D, GrooveJoint2D y DampedSpringJoint2D de Godot y anade RapierRopeJoint2D (max_distance) y RapierFixedJoint2D (soldadura). El script addons/godot-rapier2d/custom_nodes/rapier_pin_joint_2d.gd define class_name RapierPinJoint2D extends PinJoint2D con joint_type (Impulse=0 por defecto / Multibody), motor_position_enabled=false, motor_position_target_angle=0.0 (rad), motor_position_stiffness=0.0, motor_position_damping=0.0, e IK (ik_target, ik_constrain_x/y=true, ik_constrain_rotation=false, ik_damping=1.0, ik_max_iterations=10).

motor_position_* es un resorte hacia un angulo = musculo PD resuelto dentro del solver (mas estable que torque explicito por script). Para Multibody la doc exige que los cuerpos conectados no colisionen entre si y sean 'massless' -> para un ragdoll que recibe golpes usar joint_type Impulse. RapierRigidBody2D anade massless, body_skin, dominance (-127..127), soft_ccd y additional_solver_iterations (0-32) por cuerpo. Changelog: v0.8.34 'PinJoint2D softness to match Godot'. Solo hay 1 issue abierto con 'joint' en el repo (#543, 6DOF 3D). NO verifique en ejecucion que los limites angulares de PinJoint2D funcionen bien en Rapier 0.36.0 con Godot 4.7.2: los unit tests visibles solo comprueban defaults.

- Fuente: https://godot.rapier.rs/docs/reference/joints
- Confianza: medium

### 4. Rapier 2D - ajustes de solver y determinismo

Defaults de Rapier en Project Settings: Num Iterations=4, Num Internal Pgs Iterations=1, Num Internal Stabilization Iterations=1, Max Ccd Sub Steps=1, Contact Damping Ratio=5.0, Contact Natural Frequency=30.0, Length Unit 2D=100 (tamano aproximado en px de los objetos dinamicos), Normalized Allowed Linear Error=0.001, Normalized Max Corrective Velocity=10.0, Normalized Prediction Distance=0.002, Normalized Max Linear Velocity=400.

Determinismo: Rapier es localmente determinista (misma plataforma, mismas condiciones iniciales exactas) y opcionalmente cross-platform con penalizacion de rendimiento; la doc advierte que el resto de Godot (SceneTree, input, scripts) no es determinista y que repetir exige restaurar el estado fisico completo por serializacion. Godot Physics 2D no ofrece garantia de determinismo documentada (no encontre fuente). Para un juego local 2-4 jugadores el determinismo no es requisito.

- Fuente: https://godot.rapier.rs/docs/documentation/project-settings
- Confianza: high

### 4. Box2D (godot-box2d)

El repo appsinacup/godot-box2d fue archivado el 2024-06-29 (solo lectura), esta declarado sin mantenimiento, soporta Godot 4.2 con Box2D v2.4.1, licencia MIT, y sus autores redirigen a Rapier.

En la Asset Library figura como 'Godot Box2D(2.4.1) - UNMAINTAINED'. Sin compatibilidad confirmada con 4.7 (la API PhysicsServer2DExtension cambio en 4.7: _body_set_shape_as_one_way_collision anade parametro direction). Descartado.

- Fuente: https://github.com/appsinacup/godot-box2d
- Confianza: high

### 4. Cambios de fisicas 2D en Godot 4.5 / 4.6 / 4.7

No hay cambios de solver ni de joints 2D documentados en 4.5, 4.6 o 4.7. 4.5: 'chunk tilemap physics' (TileMapLayer fusiona formas de celdas) e interpolacion de fisicas 3D movida al SceneTree. 4.6: Jolt pasa a ser el motor por defecto SOLO en proyectos 3D nuevos. 4.7 (estable 2026-06-18): nueva propiedad CollisionShape2D.one_way_collision_direction y PhysicsServer2D.body_set_shape_as_one_way_collision gana parametro opcional direction (rompe compatibilidad para PhysicsServer2DExtension, es decir para addons de fisicas no recompilados).

El motor 2D por defecto sigue siendo GodotPhysics2D. La guia de migracion 4.6->4.7 no lista cambios en RigidBody2D, joints, interpolacion ni Skeleton2D. one_way_collision_direction es util para plataformas atravesables.

- Fuente: https://docs.godotengine.org/en/4.7/tutorials/migrating/upgrading_to_godot_4.7.html
- Confianza: high

### 4/8. Regresiones de RigidBody2D en Godot 4.7.x

Issue #120671 'Changing local transform in _process freezes RigidBody2D after 4.7' (abierto, 2026-06-26): cuerpos se congelan cuando un nodo PADRE cambia su position continuamente en _process; causa identificada: PR #118080 'Only propagate physics server transforms when different' (fusionado 2026-04-03, milestone 4.7). Issue #122480 'PinJoint2D glitches out since the 4.7 update: Node B is stuttering when moving Node A' (abierto, 2026-08-16, reproducible en 4.7, 4.7.1 y 4.8-dev3, no en 4.6.3; milestone 4.8; PR de arreglo #122553 'Fix RigidBody2D sync with moving parent' abierto).

Workarounds citados por el mantenedor mihe en #120671: no reasignar la posicion del padre cada frame (hacerlo en _ready o en la senal Viewport.size_changed), o activar top_level en los rigid bodies hijos. Las notas de 4.7.1 (2026-07-14) y 4.7.2 (2026-08-18) no listan arreglos de fisicas/2D/joints. No existe 4.7.3; lo mas nuevo es 4.8-dev7 (2026-09-29). Al estar el fallo en la sincronizacion nodo<->servidor (lado escena), es probable que afecte igual con Rapier (inferencia mia, no confirmada).

- Fuente: https://github.com/godotengine/godot/issues/120671
- Confianza: high

### 5. Ajustes de proyecto - defaults fisicas 2D (fuente 4.7)

Defaults en servers/physics_2d/physics_server_2d.cpp (4.7): physics/2d/default_gravity=980.0 (rango -4096..4096), default_gravity_vector=(0,1), default_linear_damp=0.1, default_angular_damp=1.0, sleep_threshold_linear=2.0, sleep_threshold_angular=~0.14 rad (8 grados), time_before_sleep=0.5 s, solver/solver_iterations=16 (rango 1..32), solver/contact_recycle_radius=1.0, solver/contact_max_separation=1.5, solver/contact_max_allowed_penetration=0.3, solver/default_contact_bias=0.8, solver/default_constraint_bias=0.2.

No encontre ajuste de proyecto de velocidad maxima lineal/angular para Godot Physics 2D; el tope hay que imponerlo por script (state.linear_velocity = state.linear_velocity.limit_length(MAX) en _integrate_forces). Valores sugeridos por mi para el juego: ticks 120; solver_iterations 16 de inicio y subir a 24-32 si los joints se estiran con knockback; gravedad 980-1400 px/s^2 a tunear segun altura del stickman (~110 px); MAX velocidad ~2500-3000 px/s (a 120 Hz = 21-25 px por tick -> plataformas de >=32 px de grosor).

- Fuente: https://raw.githubusercontent.com/godotengine/godot/4.7/servers/physics_2d/physics_server_2d.cpp
- Confianza: medium

### 5. Ajustes de proyecto - tick, pasos por frame, jitter fix

Engine/ProjectSettings 4.7: physics_ticks_per_second=60 por defecto, max_physics_steps_per_frame=8, physics_jitter_fix=0.5, physics/common/physics_interpolation=false. La doc recomienda subir max_physics_steps_per_frame si se sube mucho el tick rate, activar interpolacion si el tick no es multiplo de 60, y poner physics_jitter_fix=0 con interpolacion propia o juego en red.

La pagina oficial de troubleshooting recomienda contra tunneling e inestabilidad: activar Continuous CD en el RigidBody, hacer las formas estaticas mas gruesas que su visual, y subir Physics Ticks per Second a multiplos de 60 (120, 180, 240). 'Spiral of death': bajar ticks o subir Max Physics Steps per Frame. Dos proyectos Godot recientes de ragdoll usan exactamente 120 Hz + CCD (nitestryker/physics-lab y bernardos-gif/Game).

- Fuente: https://docs.godotengine.org/en/4.7/tutorials/physics/troubleshooting_physics_issues.html
- Confianza: high

### 5. Interpolacion de fisicas en 2D

La interpolacion de fisicas se activa en Project Settings > Physics > Common > Physics Interpolation; en 2D esta implementada del lado del servidor (RenderingServer), get_global_transform_interpolated() solo existe en 3D, solo CPUParticles2D (no GPUParticles2D) se interpola, y exige mover objetos y hacer logica en _physics_process; tras teletransportar hay que llamar reset_physics_interpolation().

Implicacion para el dibujo: si se lee body.global_position en _process para trazar lineas entre articulaciones, esas posiciones son las del ultimo tick (no interpoladas). Soluciones: (1) que cada segmento se dibuje a si mismo con un Line2D/Node2D hijo del RigidBody2D en coordenadas locales (asi hereda la interpolacion del servidor), o (2) correr a 120 Hz y aceptar dibujo por tick. Tip de la doc: probar a 10 TPS para ver fallos de interpolacion.

- Fuente: https://docs.godotengine.org/en/4.7/tutorials/physics/interpolation/using_physics_interpolation.html
- Confianza: high

### 6. Referencias open source Godot (2D)

No encontre ningun clon open source de Stick Fight en Godot 4 con ragdoll activo 2D. Referencias 2D utiles: bruno365oficial-hash/Ragdoll_Human_Being (MIT, Godot 4.6, push 2026-07-31, stickman RigidBody2D que camina y se equilibra); nitestryker/physics-lab (MIT, Godot 4.3+, push 2026-07-08, RigidBody2D+PinJoint2D, 120 ticks/s + CCD en todos los cuerpos, sistema de agarre por joints, materiales, destruccion); YuriSizov/godot-ragdollie-2d (MIT, archivado 2026-01-18, ragdoll 2D con physical bones + plugin de editor); ZagorcicA/climber-trumbler (sin licencia declarada, Godot 4.3+, push 2026-02-21, control independiente de extremidades, incluye docs/PHYSICS_TUNING_GUIDE.md); Johannled/StickmanRagdollGodot4 (sin licencia, 1 commit, 2023-06-20, abandonado).

Que aprender: Ragdoll_Human_Being -> estructura torso+piernas, standing force con RayCast2D y ciclo de piernas; physics-lab -> ajustes 120 Hz/CCD y arquitectura por componentes; climber-trumbler -> guia de tuning y limbs.gd; ragdollie -> por que PhysicalBone2D no hace falta. Los repos sin licencia solo sirven para leer, no para copiar codigo. Busquedas en la API de GitHub 'active ragdoll 2d godot' y 'stick fight clone ragdoll' dieron 0 resultados.

- Fuente: https://github.com/nitestryker/physics-lab
- Confianza: medium

### 6. Referencias open source Godot (3D / otras)

Referencias de active ragdoll en Godot que son 3D (solo conceptuales): bernardos-gif/Game 'Ink & Impact' (sin licencia, Godot 4.7.2 + Jolt, 2.5D, cada luchador = 15 rigid bodies con bisagras limitadas llevadas a una pose objetivo por motores, fisica a 120 Hz con CCD, carpetas scripts/fighter, scripts/combat, scripts/ai); TjhaiME/Godot-Active-Rigid-Ragdoll (MIT, humanoide auto-equilibrado bajando el centro de masa); R3X-G1L6AME5H/Godot-Active-Ragdolls (Godot 3.4, RigidBody + Generic6DOFJoint con motores siguiendo una animacion); V-Sekai/godot-active-ragdoll-physics-animations.

El metodo 'animation-driven' de PhysicalSkeletonModifier3D (video 0MHY2TDeMLM) no funciona tal cual en 4.3+ ni en 4.6 segun hilos del foro. Ninguno es portable directo a 2D, pero Ink & Impact confirma que la arquitectura 'pose objetivo + motores + 120 Hz + CCD' es viable en 4.7.2.

- Fuente: https://github.com/bernardos-gif/Game
- Confianza: medium

### 7. Dibujo del stickman con Line2D

Line2D 4.7: width=10.0, width_curve, default_color, gradient, texture/texture_mode (NONE/TILE/STRETCH), joint_mode LINE_JOINT_SHARP(0)/BEVEL(1)/ROUND(2), begin_cap_mode y end_cap_mode LINE_CAP_NONE/BOX/ROUND, round_precision=8, sharp_limit=2.0, antialiased=false, closed=false; metodos add_point, set_point_position, clear_points. Line2D con antialiased=true no se beneficia del batching.

Receta: por segmento un Line2D hijo del RigidBody2D con 2 puntos locales (extremos del hueso), width 6-10 px, begin/end_cap_mode=ROUND (los extremos redondos tapan las uniones), color del jugador; cabeza = circulo (draw_circle en _draw o Line2D cerrado / Sprite). Alternativa: un unico Node2D con _draw() que hace draw_line/draw_polyline/draw_circle con las posiciones globales de las articulaciones y queue_redraw() cada frame (mas control, pero sin interpolacion automatica). Trails: Line2D top_level con buffer de N puntos (posicion de mano/arma por tick), width_curve decreciente y gradient con alfa a 0.

- Fuente: https://docs.godotengine.org/en/4.7/classes/class_line2d.html
- Confianza: high

### 7. Glow en 2D

Para glow 2D la doc 4.7 da dos metodos: (1) activar Project Settings > Rendering > Viewport > HDR 2D (reiniciar editor) y dar brillo por objeto con Modulate/Self Modulate usando el slider Intensity (colores sobre-brillantes); (2) sin HDR: WorldEnvironment con glow activado, Background Mode = Canvas, bajar Glow HDR Threshold y poner la UI en un CanvasLayer (controlar con Background > Canvas Max Layer).

Con el renderer Compatibility el glow usa otra implementacion y se ocultan Levels, Normalized, Strength, Blend Mode, Mix, Map y Map Strength. Con RTX 4050 conviene Forward+ o Mobile para glow completo.

- Fuente: https://docs.godotengine.org/en/4.7/tutorials/3d/environment_and_post_processing.html
- Confianza: high

### 8. Trampas - escalado y volteo

La doc oficial indica que cuerpos fisicos o formas escalados no colisionan correctamente: hay que cambiar las dimensiones del recurso Shape (no scale), escalar solo el visual, y hacer unico el recurso (Make Unique / duplicate()) antes de redimensionar. En 2D una escala X negativa no es descomponible: Godot la convierte en escala Y negativa + rotacion de 180 grados.

Por tanto NO voltear el ragdoll con scale.x=-1. Voltear izquierda/derecha = espejar la POSE OBJETIVO (angulo -> -angulo, e inclinacion del torso con signo de la direccion) y, si hay limites por script, espejar los rangos (lower/upper -> -upper/-lower); los cuerpos no se tocan. Un stickman de lineas es simetrico, asi que no hay sprite que voltear; armas: espejar solo el nodo visual hijo.

- Fuente: https://docs.godotengine.org/en/4.7/tutorials/physics/troubleshooting_physics_issues.html
- Confianza: high

### 8. Trampas - orden de creacion, joints que explotan

Al crear cuerpos+joints en runtime, anadir el cuerpo al arbol ANTES de fijar su posicion hace que la fisica actue durante el montaje y el conjunto 'explote'; el orden correcto es fijar position y despues add_child, y solo entonces asignar joint.node_a / joint.node_b.

Otros issues abiertos relevantes: #83955 (reparentar un nodo con PinJoint2D crea offset en el joint), #63814 (despausar una escena desconecta un PinJoint2D), #107542 (PinJoint2D no funciona si process_mode esta deshabilitado al instanciar), #99260 (ghosting al quedar quieto), #36294 (tunneling de RigidBody2D con PinJoint2D), #85618 (comportamiento extrano con diferencias de masa: se manifiesta por encima de ~10:1). Reglas derivadas: el pivote es la posicion global del nodo PinJoint2D al crearse; respawn = liberar e instanciar de nuevo la escena del stickman con la raiz ya posicionada (no mover cuerpos uno a uno); no pausar con process_mode en mitad de la vida del ragdoll sin probarlo (para pausa usar get_tree().paused y verificar #63814); mantener ratio de masas entre segmentos < 10:1; can_sleep=false en todos los segmentos del personaje vivo.

- Fuente: https://forum.godotengine.org/t/pinjoint2d-behaves-very-weirdly-when-connected-at-runtime-bug/28227
- Confianza: medium

### 1. Especificacion de partida del stickman (propuesta, no de fuente)

Propuesta propia de arranque (a tunear en el spike): 11 RigidBody2D (cabeza, pecho, cadera, 2 brazos sup., 2 antebrazos, 2 muslos, 2 pantorrillas) y 10 PinJoint2D, altura total ~110 px; masas: cabeza 1.0, pecho 2.5, cadera 2.5, brazo 0.6, antebrazo 0.5, muslo 1.0, pantorrilla 0.8 (total ~11.3, ratio max/min 5:1).

Por cuerpo: CollisionShape2D CapsuleShape2D (radio 4-6 px) o CircleShape2D para cabeza (r 12); can_sleep=false; continuous_cd=CCD_MODE_CAST_RAY en cabeza, pecho, manos y pies; angular_damp_mode=REPLACE con angular_damp 3-8 en extremidades; contact_monitor=true + max_contacts_reported=4 en pies y en partes que golpean. PinJoint2D: softness=0, bias=0 (default 0.2) o 0.3-0.5 si se estiran, disable_collision=true, SIN angular_limit ni motor en Godot Physics. Fuerzas: standing F = k*(altura_obj - dist_suelo) - c*v_y, solo hacia arriba y solo si hay suelo, aplicada a cadera (y fraccion a pecho/cabeza); torque erguido PD en pecho/cadera en espacio mundo; piernas con pose objetivo ciclica (sin/cos por fase de paso); golpes = cambiar pose objetivo del brazo + impulso en la mano; aturdimiento = fuerza_muscular a 0 durante un tiempo proporcional al dano %. Knockback tipo Smash: impulso al segmento golpeado + reparto proporcional a la masa en el resto para que el cuerpo entero salga despedido sin estirar joints. Todo esto es diseno propuesto: confidence low hasta validarlo.

- Fuente: https://github.com/godotengine/godot/issues/85618
- Confianza: low

## Herramientas

- **Godot Rapier Physics 2D (godot-rapier-2d-single.zip)** v0.36.0 (2026-10-02) (opcional): Motor de fisicas 2D alternativo drop-in (GDExtension) con joints mas estables y motor de posicion en RapierPinJoint2D; para el spike A/B y como plan B/A del proyecto.
  - Instalacion: `gh release download v0.36.0 --repo appsinacup/godot-rapier-physics --pattern godot-rapier-2d-single.zip ; descomprimir y copiar solo la carpeta addons/ (queda addons/godot-rapier2d/) dentro del proyecto; luego Project Settings > Advanced > Physics > 2D > Physics Engine = Rapier2D y reiniciar el editor. Alternativa: pestana Asset Store del editor, buscar 'Rapier'.`
  - https://github.com/appsinacup/godot-rapier-physics/releases/tag/v0.36.0 | MIT, gratis
- **Godot 4.6.3-stable win64 (fallback)** 4.6.3-stable (opcional): Plan B solo si las regresiones de RigidBody2D de 4.7 (#120671, #122480) bloquean el desarrollo; en ese caso Rapier seria 0.8.34.
  - Instalacion: `Descarga manual del zip desde el archivo oficial; no instalar salvo necesidad.`
  - https://godotengine.org/download/archive/ | MIT, gratis

## Lo que debe aportar el usuario

- Decision: aceptas depender de un addon de fisicas de terceros (Rapier 2D, MIT, ~49 MB) si el spike muestra que el motor por defecto no aguanta el knockback? (si/no)
- Decision: habra multijugador online en el futuro o solo local 2-4 jugadores? (afecta a la importancia del determinismo y a la eleccion de motor)
- Referencia de 'feel': un clip corto o descripcion de que tan flojo/rigido quieres al stickman (tan blando como Stick Fight original o mas controlable tipo Smash).
- Altura deseada del stickman en pixeles y resolucion base del juego (propuesta: ~110 px de alto a 1920x1080) para fijar gravedad, masas y grosor de plataformas.
- Opcional: ver y resumir los tutoriales de YouTube que no pude leer (el de Unity 2D estilo Stick Fight enlazado en https://discussions.unity.com/t/active-ragdoll-2d/770915 y 'How to make 2D Active Ragdolls in Godot' citado en https://forum.godotengine.org/t/active-ragdolls-in-2d/140330) por si aportan valores concretos.

## Riesgos

- **Joints que se estiran, vibran o 'explotan' con knockback fuerte (reglas tipo Smash con % alto) en GodotPhysics2D.**
  - Mitigacion: 120 Hz; ratio de masas < 10:1; tope de velocidad por script; repartir el impulso de knockback entre todos los segmentos proporcional a la masa; clamp de torque PD; solver_iterations 24-32; Joint2D.bias 0.3-0.5; si persiste, cambiar a Rapier 2D (ajuste de proyecto) y usar additional_solver_iterations en RapierRigidBody2D.
- **Limites angulares y motor de PinJoint2D defectuosos en GodotPhysics2D 4.7.2 (#91691, #88481, #87513; PR #120623 sin fusionar).**
  - Mitigacion: No activarlos; limites blandos y musculos por script (funcionan en ambos motores). Re-evaluar cuando #120623 se fusione.
- **Regresiones 4.7 de sincronizacion RigidBody2D (#120671, #122480) producen cuerpos congelados o stutter.**
  - Mitigacion: Cuerpos como hijos directos de un Node2D estatico; no modificar transforms de ancestros en _process; top_level=true como workaround; plan B Godot 4.6.3 (+ Rapier 0.8.34).
- **PD explicito inestable (oscilacion/explosion) por ganancias altas en unidades de pixel.**
  - Mitigacion: Normalizar ganancias por inercia (Kp = I*wn^2, Kd = 2*zeta*I*wn), mantener wn*dt <= ~0.5, clamp de torque, angular_damp en extremidades; o usar el motor de posicion de RapierPinJoint2D (resuelto dentro del solver).
- **Dependencia de un addon GDExtension de terceros (Rapier): la ficha del Asset Store marca v0.35.2 como 'unstable', releases muy frecuentes, y cada version mayor de Godot puede romper la API PhysicsServer2DExtension (ya paso en 4.7).**
  - Mitigacion: Fijar version exacta (v0.36.0) y commitear addons/ al repo; controlador agnostico del motor para poder volver a GodotPhysics2D; no actualizar Godot ni el addon a mitad de hito; Rapier no admite colisiones asimetricas, asi que disenar capas/mascaras simetricas desde el inicio.
- **Tunneling de extremidades finas, armas y proyectiles a traves de plataformas.**
  - Mitigacion: continuous_cd (CAST_RAY en segmentos, CAST_SHAPE en proyectiles), plataformas >=32 px de grosor, 120 Hz, tope de velocidad; balas rapidas como raycast en vez de RigidBody2D.
- **El 'game feel' del ragdoll activo requiere mucho tuning iterativo y no hay referencia 2D completa en Godot; un principiante puede atascarse.**
  - Mitigacion: Primer hito = solo stickman (parado, caminar, saltar, caer, levantarse) con todos los parametros como @export y una escena de pruebas con sliders/debug draw; copiar la estructura de Ragdoll_Human_Being (MIT) como punto de partida; fallback de diseno: control por angular_velocity mezclado con fisica.
- **Dibujo con stutter en monitores de alta frecuencia porque en 2D no existe get_global_transform_interpolated().**
  - Mitigacion: Dibujar cada segmento como hijo de su RigidBody2D (interpolacion del servidor) y activar physics_interpolation, llamando reset_physics_interpolation() al instanciar; o mantener 120 Hz sin interpolacion.
- **Pausa y cambios de process_mode rompen joints (#63814 despausar desconecta PinJoint2D; #107542 process mode deshabilitado al instanciar).**
  - Mitigacion: Probar la pausa temprano en el spike; evitar PROCESS_MODE_DISABLED en stickmen vivos; si falla, pausar con Engine.time_scale=0 o congelando input/logica en lugar del arbol.
- **Rendimiento: 4 jugadores x 11 cuerpos x 10 joints a 120 Hz + armas + trampas.**
  - Mitigacion: Es poca carga para un Ryzen 7 7735HS (unos 44 cuerpos de personaje); aun asi usar capas por jugador en vez de excepciones masivas, formas primitivas (capsula/circulo) y limitar proyectiles simultaneos. No medido.

## Verificacion adversarial

- **[confirmed]** 1. godot-rapier-physics (appsinacup) publico v0.36.0 el 2026-10-02, licencia MIT, y bin2d/addons/godot-rapier2d/godot-rapier2d.gdextension declara compatibility_minimum 4.7.
  - Correccion: Evidencia directa: API de GitHub -> tag_name v0.36.0, published_at 2026-10-02T13:02:58Z, prerelease false. Assets: godot-rapier-2d-single.zip (55.781.083 bytes), godot-rapier-3d-single.zip, static-rapier-2d-single.zip, static-rapier-3d-single.zip. API del repo: license spdx_id MIT, archived false, 1017 estrellas. Archivo raw en el tag v0.36.0: entry_symbol = "rapier_2d_init", compatibility_minimum = 4.7. Matiz: TODAS las releases desde v0.8.36 (CHANGELOG: 'Update to Godot 4.7') exigen 4.7; comprobado que v0.8.40 y v0.35.0 tambien declaran 4.7 y que v0.8.35 (2026-06-17) declara 4.6.
  - Fuente: https://api.github.com/repos/appsinacup/godot-rapier-physics/releases/tags/v0.36.0
- **[confirmed]** 2. En Godot 4.7.2 los limites angulares y el motor de PinJoint2D (GodotPhysics2D) siguen afectados por #91691 y #88481, y el PR #120623 'Fix PinJoint2D limits and motor' no esta fusionado (abierto, milestone 4.x).
  - Correccion: API GitHub: #91691 '2D physics pin joint angular limits do nothing' state open (creado 2024-05-08); #88481 'Angular Limit from Pinjoint2D causes to rotate Node B erraticly.' state open (2024-02-18); PR #120623 state open, merged false, milestone 4.x, creado 2026-06-25, ultima actualizacion 2026-08-13. El PR declara arreglar #91691, #88481, #87513 y #79863. Codigo de la rama 4.7 (modules/godot_physics_2d/godot_joints_2d.cpp): initial_angle = A->get_transform().get_origin().angle_to_point(B->get_transform().get_origin()) y en pre_solve diff_vector = B.origin - A.origin rotado por -initial_angle -> el limite se calcula con las posiciones de los origenes, no con la rotacion relativa. El motor solo hace 'wr -= motor_target_velocity' (sesgo de velocidad, sin limite de torque). Matiz: #87513 ('PinJoint2D Motor has weird units') esta abierto pero etiquetado discussion/documentation/needs testing, no 'bug'. La doc de la clase PinJoint2D 4.7 no advierte de nada de esto.
  - Fuente: https://api.github.com/repos/godotengine/godot/pulls/120623
- **[confirmed]** 3. Godot 4.7 introdujo regresiones de RigidBody2D aun abiertas: #120671 (congelado al modificar el transform de un nodo padre en _process, causado por PR #118080) y #122480 (milestone 4.8, PR #122553 sin fusionar); las notas de 4.7.1 y 4.7.2 no incluyen arreglos de fisicas 2D.
  - Correccion: Confirmado con matices importantes. #120671 'Changing local transform in _process freezes RigidBody2D after 4.7': open, SIN milestone, etiquetas discussion/topic:physics/topic:2d (no 'bug' ni 'regression'). Causa por bisect (comentario de Schnorg 2026-07-15): commit del PR #118080 'Only propagate physics server transforms when different' (fusionado 2026-04-03, milestone 4.7). mihe (mantenedor de fisicas) dice que es 'effectively a duplicate of #121038' (cerrado 2026-07-16), que #118080 NO debe revertirse y que el bug real esta en CanvasItem (_set_global_invalid(true) con block_transform_notify activo). No hay PR de arreglo enlazado. Workarounds dados por mihe: (a) mover el cambio de transform del padre a _ready, (b) hacerlo en _physics_process, (c) top_level = true en los RigidBody2D. #122480: titulo real 'PinJoint2D glitches out since the 4.7 update: Node B is stuttering when moving Node A'; el repro es un CharacterBody2D unido por PinJoint2D a un RigidBody2D (no solo 'padre movil'); open, milestone 4.8, reproducible en 4.7-stable, 4.7.1 y 4.8-dev3, no en 4.6.3. PR #122553 'Fix RigidBody2D sync with moving parent': open, merged false, creado 2026-08-18, milestone 4.8. 4.7.1 (2026-07-14, 89 commits) y 4.7.2 (2026-08-18, 62 commits): ninguna entrada de fisicas en el blog ni en el compare de commits. OJO: no esta verificado que 'jerarquia correcta' evite #122480; ese bug afecta precisamente a un diseno hibrido CharacterBody2D + joint + RigidBody2D.
  - Fuente: https://api.github.com/repos/godotengine/godot/issues/120671/comments
- **[confirmed]** 4. appsinacup/godot-box2d fue archivado el 2024-06-29, solo declara soporte para Godot 4.2 con Box2D 2.4.1 y sus autores redirigen a Rapier.
  - Correccion: La pagina del repo indica archivado (solo lectura) el 29-jun-2024, Godot v4.2, Box2D v2.4.1, y el README dice que se centran en godot rapier physics y recomienda probar rapier2d. En la Asset Library figura como 'Godot Box2D(2.4.1) - UNMAINTAINED'. No encontre ningun GDExtension de Box2D v3 mantenido para Godot 4.7 (busqueda rapida, no exhaustiva).
  - Fuente: https://github.com/appsinacup/godot-box2d
- **[confirmed]** 5. En el codigo fuente de Godot 4.7: physics/2d/solver/solver_iterations = 16 (rango 1-32), default_gravity = 980, default_linear_damp = 0.1, default_angular_damp = 1.0, default_constraint_bias = 0.2; physics/common/physics_ticks_per_second = 60.
  - Correccion: Verbatim en servers/physics_2d/physics_server_2d.cpp (rama 4.7): solver_iterations hint "1,32,1,or_greater" valor 16 (el 'or_greater' significa que 32 NO es un maximo duro, solo el tope del slider); default_gravity 980.0; default_linear_damp 0.1; default_angular_damp 1.0; solver/default_constraint_bias 0.2 (la ruta completa es physics/2d/solver/default_constraint_bias); ademas default_contact_bias 0.8, contact_max_allowed_penetration 0.3, time_before_sleep 0.5. En main/main.cpp: physics_ticks_per_second 60 (rango 1-1000), max_physics_steps_per_frame 8, physics_jitter_fix 0.5. IMPORTANTE: los ajustes physics/2d/solver/* son de GodotPhysics2D; Rapier usa los suyos (physics/rapier/solver/num_iterations = 4 por defecto, length_unit_2d = 100 px por metro, max_ccd_sub_steps = 1).
  - Fuente: https://raw.githubusercontent.com/godotengine/godot/4.7/servers/physics_2d/physics_server_2d.cpp
- **[confirmed]** 6. En la documentacion de Godot 4.7 SkeletonModification2DPhysicalBones esta marcada experimental y el issue #78367 'PhysicalBone2D does not work' sigue abierto.
  - Correccion: Doc 4.7: 'Experimental: Physical bones may be changed in the future to perform the position update of Bone2D on their own, without needing this resource.' Issue #78367: state open, creado 2023-06-17, etiquetas bug/topic:physics/topic:2d, sin milestone.
  - Fuente: https://docs.godotengine.org/en/4.7/classes/class_skeletonmodification2dphysicalbones.html
- **[confirmed]** 7. addons/godot-rapier2d/custom_nodes/rapier_pin_joint_2d.gd define RapierPinJoint2D (extends PinJoint2D) con motor_position_enabled, motor_position_target_angle, motor_position_stiffness y motor_position_damping.
  - Correccion: Archivo leido en el tag v0.36.0: 'class_name RapierPinJoint2D / extends PinJoint2D'. motor_position_enabled: bool = false; motor_position_target_angle: float = 0.0 (RADIANES, hint -180..180 radians_as_degrees); motor_position_stiffness: float = 0.0 (el script lo fuerza a 0.00001 si es 0); motor_position_damping: float = 0.0. Llama a RapierPhysicsServer2D.joint_set_motor_position_options(rid, target_angle, stiffness, damping, enabled). Tambien expone joint_type (enum Impulse=0 / Multibody=1), ik_target, ik_constrain_x/y/rotation, ik_damping, ik_max_iterations. RIESGO NO RESUELTO: la doc oficial (godot.rapier.rs/docs/documentation/joints) describe los motores de velocidad/posicion dentro de la seccion de multibody joints y dice que con multibody 'the rigidbodies need to not collide with each other and be massless'; no pude confirmar que el motor de posicion funcione con joint_type Impulse (el modo por defecto y el necesario para un ragdoll con masa y colisiones). Tampoco esta documentado si Rapier respeta angular_limit_enabled/lower/upper del PinJoint2D base, ni las unidades de stiffness/damping. Hay que probarlo en el spike antes de basar el diseno en ello.
  - Fuente: https://raw.githubusercontent.com/appsinacup/godot-rapier-physics/v0.36.0/bin2d/addons/godot-rapier2d/custom_nodes/rapier_pin_joint_2d.gd
- **[confirmed]** 8. Segun Game Developer (2018-10-15) 'How Landfall Games finds the fun in physics engines', la animacion fisica de Landfall (reutilizada en Stick Fight) aplica torque a las piernas segun curvas de animacion, un Standing Handler empuja torso y cabeza hacia arriba segun la distancia cabeza-suelo, y un Balance aplica fuerzas a piernas y pies.
  - Correccion: Articulo de Jack Yarwood, 15-oct-2018. Confirmados: torque en piernas segun curvas de animacion para el ciclo de andar; standing handler que mide distancia cabeza-suelo y aplica fuerza hacia arriba a torso y cabeza segun una curva (X = distancia al suelo, Y = fuerza); step handler; balance script ('adds force to the legs and feet to try to keep them in position to help support the body', cita de Wilhelm Nylund). MATIZ: el sistema descrito es el de TABS (Totally Accurate Battle Simulator); sobre Stick Fight el articulo solo dice 'The new approach is similar to how they handled the animation on another one of their games, Stick Fight: The Game'. Es decir 'similar a', no 'reutilizado en': no hay confirmacion de los componentes exactos ni de los valores del Stick Fight original.
  - Fuente: https://www.gamedeveloper.com/design/how-landfall-games-finds-the-fun-in-physics-engines
- **[confirmed]** HERRAMIENTA: Godot Rapier Physics 2D v0.36.0 se instala con 'gh release download v0.36.0 --repo appsinacup/godot-rapier-physics --pattern godot-rapier-2d-single.zip', copiando solo addons/ y poniendo Project Settings > Advanced > Physics > 2D > Physics Engine = Rapier2D; alternativa pestana Asset Store; MIT gratis.
  - Correccion: El asset godot-rapier-2d-single.zip existe en v0.36.0 (55,8 MB) y la sintaxis de gh es valida (gh release download [<tag>] -R/--repo, -p/--pattern; anadir -D <dir> para elegir destino). README v0.36.0 verbatim: 'Download the latest github release and move only the addons folder into your project addons folder' y 'go to Advanced Settings -> Physics -> 2D or 3D. Change Physics Engine to Rapier2D or Rapier3D'; opcion automatica: pestana 'Asset Store' del editor, asset 'Rapier Physics 2D' (el changelog de Godot 4.7.1/4.7.2 confirma que el editor 4.7 tiene 'Asset Store'). Cautelas: (1) gh normalmente exige estar autenticado (comprobar con 'gh auth status'); alternativa sin login: descargar https://github.com/appsinacup/godot-rapier-physics/releases/download/v0.36.0/godot-rapier-2d-single.zip con curl -L. (2) No descargue el zip (solo lectura), asi que la estructura interna addons/godot-rapier2d/ se infiere del repo (bin2d/addons/godot-rapier2d) y del README. (3) No pude ver el listado en store.godotengine.org (la busqueda no devolvio resultados parseables).
  - Fuente: https://raw.githubusercontent.com/appsinacup/godot-rapier-physics/v0.36.0/README.md
- **[confirmed]** HERRAMIENTA: Godot 4.6.3-stable win64 como fallback, descarga manual desde el archivo oficial, MIT gratis.
  - Correccion: Existe: tag 4.6.3-stable publicado 2026-05-20, asset Godot_v4.6.3-stable_win64.exe.zip. PERO el fallback es INCOMPATIBLE con Rapier v0.36.0 (compatibility_minimum = 4.7; Godot 4.6.3 se negara a cargar el GDExtension). Para 4.6.3 la ultima release valida de Rapier es v0.8.35 (2026-06-17, compatibility_minimum = 4.6), cuyos assets tienen OTRO nombre: godot-rapier-2d-single-simd-parallel.zip y godot-rapier-2d-single-enhanced-determinism.zip. El motor de posicion existe desde v0.8.30 segun CHANGELOG ('Add motor position targeting'), pero no verifique el script en v0.8.35. Ademas un proyecto guardado en 4.7 no se abre limpiamente en 4.6 (downgrade no soportado): el fallback hay que decidirlo antes de avanzar, no despues.
  - Fuente: https://raw.githubusercontent.com/appsinacup/godot-rapier-physics/v0.8.35/bin2d/addons/godot-rapier2d/godot-rapier2d.gdextension
- **[uncertain]** RESUMEN pto 1: no existe ningun proyecto open source en Godot 4 con ragdoll activo 2D tipo stickman que sirva de base.
  - Correccion: No encontre un clon de Stick Fight en Godot 4, pero si aparecio un candidato que el investigador no evaluo: github.com/bruno365oficial-hash/Ragdoll_Human_Being (Godot 4.6 segun la Asset Library, MIT, 'a stickman that walks automatically, and a player that you can control with the arrow keys', 0 estrellas, 7 commits). No pude confirmar si es 2D ni si usa RigidBody2D+PinJoint2D+torque; merece 10 minutos de inspeccion como referencia. Referencias 3D: R3X-G1L6AME5H/Godot-Active-Ragdolls (Godot 3.4, Generic6DOFJoint).
  - Fuente: https://github.com/bruno365oficial-hash/Ragdoll_Human_Being
- **[confirmed]** RESUMEN pto 7: la doc oficial recomienda multiplos de 60 ticks/s; la interpolacion de fisicas 2D es server-side y get_global_transform_interpolated() es solo 3D.
  - Correccion: Doc 4.7 troubleshooting: 'Multipliers of the default value of 60 (such as 120, 180 or 240) should be preferred for a smooth appearance on most displays' (la razon citada es suavidad visual; para tunneling recomienda Continuous CD, formas mas gruesas y subir ticks). Doc 4.7 interpolacion: 'get_global_transform_interpolated() is currently only available for 3D' y 'Physics interpolation in 2D is implemented on the server side'; en 2D solo CPUParticles2D se interpolan (GPUParticles2D no).
  - Fuente: https://docs.godotengine.org/en/4.7/tutorials/physics/interpolation/2d_and_3d_physics_interpolation.html

### Huecos detectados

- FALLBACK ROTO: el plan lista Godot 4.6.3 como fallback y Rapier v0.36.0 como motor, pero son incompatibles (todas las releases de Rapier desde v0.8.36 exigen Godot 4.7). Falta fijar la pareja de versiones del fallback: Godot 4.6.3 + Rapier v0.8.35 (assets godot-rapier-2d-single-simd-parallel.zip / -enhanced-determinism.zip). Fuente: https://api.github.com/repos/appsinacup/godot-rapier-physics/releases/tags/v0.8.35
- LIMITACIONES DE RAPIER NO MENCIONADAS (README v0.36.0): no soporta colisiones asimetricas; la comprobacion es '(A.layer & B.mask) != 0 || (B.layer & A.mask) != 0'. Esto rompe esquemas de capas tipicos (segmentos del propio ragdoll, proyectil que no golpea a su dueno, plataformas atravesables) y obliga a disenar layers/masks simetricos desde el dia 1. Ademas intersect_point ignora cuerpos con input_pickable off (ajuste physics/rapier/queries/point_query_honors_pickable). Fuente: https://raw.githubusercontent.com/appsinacup/godot-rapier-physics/v0.36.0/README.md
- BUGS ABIERTOS DE RAPIER relevantes para este juego (no evaluados): #610 'CCD between fast moving dynamic objects tunnel' (balas contra extremidades), #644 y #625 ghost collisions 2D (CollisionPolygon2D y circulos), #640 deadlock del solver paralelo (cuelgue duro), #630 cargar escenas con multithreading rompe la fisica (afecta a ResourceLoader.load_threaded_request para niveles), #529 rotacion de RigidBody2D con stutter, #645/#643 overrides de Area con cuerpos multi-shape. Fuente: https://api.github.com/repos/appsinacup/godot-rapier-physics/issues?state=open
- AJUSTES PROPIOS DE RAPIER sin cubrir: physics/rapier/solver/num_iterations (def 4), num_internal_pgs_iterations (1), max_ccd_sub_steps (1), length_unit_2d (100 px = 1 m), normalized_max_linear_velocity (400, techo de velocidad por paso que puede recortar knockbacks fuertes estilo Smash), contact_natural_frequency (30), contact_damping_ratio (5). El solver_iterations=16 de Godot no aplica a Rapier. Fuente: https://godot.rapier.rs/docs/documentation/project-settings
- MOTOR DE POSICION DE RAPIER sin validar: la doc lo describe junto a multibody joints, que exigen cuerpos 'massless' y sin colision entre si; no esta confirmado que funcione en joints Impulse, ni respecto a que angulo de referencia se mide target_angle, ni unidades de stiffness/damping, ni si Rapier respeta angular_limit_* del PinJoint2D base. Tampoco hay plan B escrito (PD por script con apply_torque) con criterio de decision. Fuente: https://godot.rapier.rs/docs/documentation/joints
- AREA2D EN RAPIER ambiguo: la tabla 'Collision Objects' de godot.rapier.rs/docs/progress se lee como 'Area: no implementado en Rapier Lib', pero existe custom_nodes/rapier_area_2d.gd, la home dice que Areas estan soportadas y hay issues sobre overrides de area. Como las zonas de muerte, hitboxes y recogida de armas dependen de Area2D (body_entered, monitoring), hay que probarlo en el spike. Fuente: https://godot.rapier.rs/docs/progress/
- FALTA EL SPIKE DEFINIDO: no hay prueba A/B concreta GodotPhysics2D vs Rapier (misma escena, 4 ragdolls x ~10-11 cuerpos + 10 joints a 120 Hz, armas y proyectiles) ni criterios de aceptacion (se mantiene de pie N segundos, no explota con impulso X, coste de frame, comportamiento al reaparecer). Cambiar de motor despues obliga a retunear todas las ganancias porque escalas y solver difieren.
- CONTROL PD sin detalle tecnico: donde aplicar el torque (_integrate_forces(state) vs _physics_process), torque igual y opuesto en el cuerpo padre (accion-reaccion) para no inyectar momento neto, envoltura de angulos con angle_difference()/wrapf, saturacion de torque, limite de estabilidad de kp/kd respecto a inercia y dt (120 Hz), como leer la inercia real (PhysicsServer2D.body_get_direct_state(rid).inverse_inertia), ratios de masa entre segmentos unidos (<~10:1), uso de PinJoint2D.softness y Joint2D.bias/disable_collision. Los valores de partida de masas/ganancias quedaron como 'low' sin metodo de tuning (panel de sliders en juego + Resource por articulacion).
- REGLAS SMASH SOBRE UN RAGDOLL no tratadas: como aplicar knockback a un cuerpo multi-segmento (impulso repartido por masa a todos los segmentos vs solo torso; estiramiento/explosion de joints con impulsos altos), formula de knockback en funcion del % y del peso, hitstun = bajar ganancias musculares durante X ms, que cuerpo define la posicion para las blast zones (cadera/torso), invulnerabilidad al reaparecer, y teletransporte/respawn de 11 cuerpos unidos (fijar transform y velocidades de todos en el mismo tick via PhysicsServer2D.body_set_state o _integrate_forces, y reset_physics_interpolation()).
- RIESGO DE DISENO sin alternativa: solo se propone ragdoll 100% fisico. Falta evaluar el hibrido (CharacterBody2D/capsula como autoridad de movimiento y knockback + ragdoll cosmetico que la sigue por PD), mucho mas controlable para un Smash y para un desarrollador solo. Ojo: el bug #122480 (4.7.x) afecta justo a CharacterBody2D unido por PinJoint2D a RigidBody2D, y no esta verificado que la 'jerarquia correcta' lo evite. Fuente: https://api.github.com/repos/godotengine/godot/issues/122480
- WORKAROUNDS OFICIALES de #120671 no recogidos con precision: segun mihe, nunca modificar en _process el transform de un ancestro de RigidBody2D; hacerlo en _ready o _physics_process, o poner top_level = true en los cuerpos. El issue no tiene milestone ni PR de arreglo, asi que no hay fecha de solucion; conviene tambien fijar la version del editor (no auto-actualizar a 4.8) y commitear el addon v0.36.0 en el repo. Fuente: https://api.github.com/repos/godotengine/godot/issues/120671/comments
- AUTOCOLISION Y CAPAS: no se define el esquema collision_layer/collision_mask para 4 jugadores (segmentos propios entre si, contra otros jugadores, armas en mano, proyectiles propios, mundo, plataformas one-way), ni el uso de add_collision_exception_with entre segmentos no adyacentes. one_way_collision con extremidades RigidBody2D es poco fiable y no se menciona.
- DETECCION DE SUELO para el Standing/Balance Handler sin especificar: RayCast2D o ShapeCast2D desde cadera/cabeza, que hacer en pendientes, plataformas moviles y bordes, y como detectar 'en el aire' para saltos y recuperacion.
- ARMAS no cubiertas en esta area: como se sujeta el arma a la mano (PinJoint2D, RapierFixedJoint2D, reparent con colision desactivada), apuntado de brazos (IK analitica de 2 huesos -> angulos objetivo del PD), retroceso como impulso, y proyectiles (RigidBody2D con CCD vs hitscan por raycast, dado el bug de tunneling #610 de Rapier).
- DIBUJO E INTERPOLACION: consecuencia no extraida de que get_global_transform_interpolated() no existe en 2D. Un unico Line2D cuyos puntos se recalculan en _process leyendo global_position de los cuerpos usa transforms del ultimo tick (no interpolados) y vibra en monitores >60 Hz. Solucion a decidir: un Line2D/Polygon2D hijo de cada RigidBody2D (se interpola solo, caps redondos para tapar las uniones) o depender de 120 Hz. GPUParticles2D no se interpola en 2D (solo CPUParticles2D).
- REFERENCIA ORIGINAL debil: el articulo de Game Developer describe TABS y solo dice que el enfoque es 'similar' al de Stick Fight; no hay fuente primaria sobre el rig real de Stick Fight (numero de segmentos, si usa Rigidbody2D o 3D bloqueado en un plano, fuerzas). El plan debe tratarlo como inspiracion, no como especificacion a portar.
- MULTIJUGADOR/DETERMINISMO sin decidir: si en el futuro hay online, Rapier tiene abierto #534 (desync en resimulacion de rollback) y GodotPhysics2D no es determinista; la decision local-only vs online condiciona el motor de fisicas y no aparece en el resumen.
- NOTA DE METODO: las paginas HTML se leyeron a traves de un modelo resumidor (WebFetch); las fechas, estados y valores citados salen de JSON de la API de GitHub y de archivos raw, que son fiables, pero las citas literales de comentarios y tablas (por ejemplo la fila Area de la tabla de Rapier) conviene releerlas directamente si una decision depende de ellas.


class_name StickmanConfig
extends Resource
## Medidas y parametros fisicos del stickman. Los valores viven en data/stickman_config.tres;
## la topologia (que hueso cuelga de cual) es fija y esta en las tablas de abajo.
##
## Convencion: de pie, todos los huesos estan verticales con rotation = 0. Las posiciones se dan
## relativas al centro de la cadera, con Y positiva hacia abajo.

enum Joint {
	WAIST,
	NECK,
	SHOULDER_NEAR,
	ELBOW_NEAR,
	SHOULDER_FAR,
	ELBOW_FAR,
	HIP_NEAR,
	KNEE_NEAR,
	HIP_FAR,
	KNEE_FAR,
}

const JOINT_COUNT: int = 10
const MAX_ATTACK_MUSCLE_SPEED: float = 4.0
const MAX_SOFT_STRENGTH: float = 4.0
const JOINT_NAMES: Array[StringName] = [
	&"Waist",
	&"Neck",
	&"ShoulderNear",
	&"ElbowNear",
	&"ShoulderFar",
	&"ElbowFar",
	&"HipNear",
	&"KneeNear",
	&"HipFar",
	&"KneeFar",
]
## Por articulacion, en orden de Joint y con los padres siempre antes que sus hijos.
const JOINT_CHILD: Array[int] = [
	Segment.Id.CHEST,
	Segment.Id.HEAD,
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.FOREARM_NEAR,
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.FOREARM_FAR,
	Segment.Id.THIGH_NEAR,
	Segment.Id.SHIN_NEAR,
	Segment.Id.THIGH_FAR,
	Segment.Id.SHIN_FAR,
]
const JOINT_PARENT: Array[int] = [
	Segment.Id.HIP,
	Segment.Id.CHEST,
	Segment.Id.CHEST,
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.CHEST,
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.HIP,
	Segment.Id.THIGH_NEAR,
	Segment.Id.HIP,
	Segment.Id.THIGH_FAR,
]
## Extremo del padre donde va el pivote: -1 = arriba, +1 = abajo.
const JOINT_PARENT_END: Array[float] = [-1.0, -1.0, -1.0, 1.0, -1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
## Hacia donde cuelga el hijo desde el pivote: -1 = hacia arriba, +1 = hacia abajo.
const JOINT_CHILD_DIR: Array[float] = [-1.0, -1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
## 1 si el pivote se desplaza `shoulder_drop` hacia abajo desde el extremo del padre (hombros).
const JOINT_USES_SHOULDER_DROP: Array[float] = [0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0]

@export_group("Por segmento (orden de Segment.Id)")
@export var masses: PackedFloat32Array = PackedFloat32Array(
	[1.0, 2.5, 2.5, 0.6, 0.5, 0.6, 0.5, 1.0, 0.8, 1.0, 0.8]
)
## Distancia entre los dos extremos del hueso (px).
@export var bone_lengths: PackedFloat32Array = PackedFloat32Array(
	[20.0, 28.0, 14.0, 20.0, 20.0, 20.0, 20.0, 24.0, 24.0, 24.0, 24.0]
)
## Radio de la capsula de colision (de la cabeza, el radio del circulo).
@export var radii: PackedFloat32Array = PackedFloat32Array(
	[10.0, 6.0, 6.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0]
)
## Altura total de la capsula de colision, tapas incluidas (la cabeza la ignora).
@export var capsule_heights: PackedFloat32Array = PackedFloat32Array(
	[20.0, 40.0, 26.0, 28.0, 28.0, 28.0, 28.0, 32.0, 32.0, 32.0, 32.0]
)
@export var angular_damps: PackedFloat32Array = PackedFloat32Array(
	[2.0, 2.0, 2.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0]
)
@export var frictions: PackedFloat32Array = PackedFloat32Array(
	[0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 0.9, 0.4, 0.9]
)

@export_group("Musculos (por segmento, orden de Segment.Id)")
## Espacio del angulo objetivo de cada segmento: 0 = mundo (fuerza "trampa", sin reaccion en el padre),
## 1 = relativo al padre (con torque igual y opuesto en el padre).
@export var muscle_spaces: PackedInt32Array = PackedInt32Array([1, 0, 0, 1, 1, 1, 1, 0, 1, 0, 1])
## Frecuencia natural del musculo (Hz). A 120 Hz de fisica el tope util es ~8.5. Las piernas van a 8
## para seguir el ciclo de carrera: a 5 Hz el muslo solo alcanzaba 10 de los 38 grados (medido en 1g).
## Ojo: es la frecuencia NOMINAL. El PD implicito (ADR-004) responde mas despacio, y mas cuanto mas
## amortiguado esta el musculo: los brazos, a 5 Hz nominales, oscilan a unos 2 Hz (docs/TUNING.md).
@export var muscle_freqs_hz: PackedFloat32Array = PackedFloat32Array(
	[6.0, 8.0, 7.0, 5.0, 5.0, 5.0, 5.0, 8.0, 8.0, 8.0, 8.0]
)
## Amortiguamiento relativo (1 = critico). La cabeza y los brazos van poco amortiguados (0.3): cuelgan,
## siguen el movimiento del cuerpo con retraso y oscilan un par de veces antes de parar ("cuerpos de
## gelatina", docs/ESTILO.md). Torso y piernas siguen en 1: sostienen al personaje.
@export var muscle_zetas: PackedFloat32Array = PackedFloat32Array(
	[0.3, 1.0, 1.0, 0.3, 0.3, 0.3, 0.3, 1.0, 1.0, 1.0, 1.0]
)
## Amortiguamiento relativo que le queda a un musculo con la fuerza a 0 (para que el ragdoll flojo no
## gire sin freno). No depende del `muscle_zetas` del musculo.
@export var muscle_base_damp: float = 0.15
## Lo mismo para los musculos en espacio mundo (pecho, cadera y muslos). Su amortiguacion frena el giro
## respecto al mundo, no respecto al padre: con el mismo 0.15 un cuerpo lanzado no podia girar en el
## aire (el giro del lanzamiento se paraba en menos de 0.1 s y volaba tieso y derecho; medido en 4e).
@export var muscle_base_damp_world: float = 0.0
## El error angular se satura a este valor (rad) para que un objetivo lejano no dispare el torque.
@export var muscle_max_error: float = 1.0

@export_group("Blandura")
## "Blandura": un valor de 0 a 1 que sube de golpe cuando el stickman recibe un golpe (tambien, mas
## flojo, al aterrizar o al acabar un ataque propio) y vuelve a 0 en rampa. Con blandura 1 la rigidez
## de cada musculo (por segmento, orden de Segment.Id) se multiplica por `soft_strengths` y su
## amortiguamiento relativo por `soft_zeta_scales`; entre 0 y 1 se interpola. El pecho cede y casi no
## se amortigua (se dobla y vuelve pasandose); la cabeza y los brazos se amortiguan menos y los brazos
## ademas se tensan (x3) para oscilar mas deprisa; la cadera y las piernas no cambian: estar de pie
## manda. Un cuerpo flojo por un lanzamiento no la usa hasta que empieza a levantarse.
@export var soft_strengths: PackedFloat32Array = PackedFloat32Array(
	[1.0, 0.6, 1.0, 3.0, 3.0, 3.0, 3.0, 1.0, 1.0, 1.0, 1.0]
)
@export var soft_zeta_scales: PackedFloat32Array = PackedFloat32Array(
	[0.3, 0.04, 1.0, 0.3, 0.3, 0.3, 0.3, 1.0, 1.0, 1.0, 1.0]
)
## Con la blandura de un flinch a 1, el freno horizontal de quien esta quieto se multiplica por esto:
## el cuerpo cede unos px y vuelve en vez de quedarse clavado. En cuanto el jugador pide moverse, o
## si la blandura viene de otra cosa, el freno es el de siempre.
@export var soft_brake_scale: float = 0.05
## Ticks que la blandura se queda en su maximo antes de empezar a bajar.
@export var soft_hold_ticks: int = 12
## Ticks que tarda la blandura en bajar de 1 a 0 (baja siempre a ese ritmo: una de 0.5 tarda la mitad).
@export var soft_recover_ticks: int = 60
## Blandura que da un flinch (un lanzamiento da siempre 1, que empieza a bajar al acabar el aturdimiento).
@export var flinch_softness: float = 1.0
## Blandura que se da el propio atacante cuando su golpe deja de detectar, haya dado o no...
@export var attack_recoil_softness: float = 0.9
## ...y empujon (px/s) que recibe entonces su pecho hacia atras (la cadera, el contrario).
@export var attack_recoil_speed: float = 100.0
## Blandura al aterrizar: 0 cayendo a `land_soft_min_speed` px/s o menos, `land_softness` cayendo a
## `land_soft_full_speed` o mas (un salto entero aterriza a unos 620 px/s).
@export var land_softness: float = 0.6
@export var land_soft_min_speed: float = 200.0
@export var land_soft_full_speed: float = 600.0

@export_group("Limites (por articulacion, orden de Joint)")
## Rango del angulo del hijo respecto al padre, en grados y con "hacia delante" positivo.
@export var limit_min_deg: PackedFloat32Array = PackedFloat32Array(
	[-20.0, -35.0, -60.0, 0.0, -60.0, 0.0, -35.0, -140.0, -35.0, -140.0]
)
@export var limit_max_deg: PackedFloat32Array = PackedFloat32Array(
	[35.0, 35.0, 175.0, 145.0, 175.0, 145.0, 110.0, 0.0, 110.0, 0.0]
)
## Rigidez del resorte de limite como multiplo de la del musculo de esa articulacion.
@export var limit_stiffness_factor: float = 3.0

@export_group("Equilibrio")
## Altura a la que se sostiene el centro de la cadera sobre el suelo (px). Con las piernas rectas
## serian 59 (55 de huesos + 4 que sobresale la capsula del pie): a 56 quedan un poco flexionadas y
## los pies apoyan. Por debajo de ~55 las piernas sostienen la cadera por encima del objetivo y la
## fuerza de sosten se queda a cero (medido en 1f).
@export var stand_height: float = 56.0
## Frecuencia (Hz) y amortiguamiento del resorte vertical que sostiene la cadera.
@export var stand_freq_hz: float = 3.5
@export var stand_zeta: float = 1.0
## Parte del peso que la fuerza de sosten compensa siempre que hay suelo (el resto lo pone el resorte).
@export var stand_weight_support: float = 0.9
## Tope de la fuerza de sosten, en multiplos del peso.
@export var stand_max_weights: float = 4.0
## Lo mas que el resorte de sosten "ve" que le falta a la cadera para llegar a su altura (px). Con la
## cadera muy baja (tumbado tras un golpe) el resorte tiraba con todo y el cuerpo salia despedido
## hacia arriba; con el tope sube a velocidad limitada (unos 11 px/s por px de tope: 150 px/s).
@export var stand_max_rise_error: float = 14.0
## Barrido de suelo: un circulo de este radio que baja desde la cadera esta distancia.
@export var ground_cast_radius: float = 6.0
@export var ground_cast_length: float = 78.0
## Hay suelo si la cadera esta a menos de stand_height + enter; deja de haberlo por encima de + exit.
@export var ground_enter_margin: float = 6.0
@export var ground_exit_margin: float = 12.0
## Control de velocidad horizontal: aceleracion = clamp((objetivo - actual) * gain, +-accel).
@export var move_gain: float = 12.0
@export var move_accel_ground: float = 2800.0
## En el aire se dirige con menos fuerza, y solo mientras el jugador empuja el mando.
@export var move_accel_air: float = 1400.0

@export_group("Salto")
## Velocidad vertical al saltar (px/s). En el vacio, 626 daria un apice de 200 px con gravedad 980;
## medido en 1h hacen falta 652 (con 626 se quedaba en 184).
@export var jump_speed: float = 652.0
@export var air_jump_speed: float = 560.0
## Saltos en el aire por vuelo.
@export var air_jumps: int = 1
## Ticks tras dejar un borde en los que aun se puede saltar "desde el suelo" (0.1 s).
@export var coyote_ticks: int = 12
## Ticks que una pulsacion de salto sigue valiendo si se aterriza despues (0.15 s).
@export var jump_buffer_ticks: int = 18

@export_group("Plataformas atravesables")
## Ticks que abajo + salto apaga la plataforma (0.35 s).
@export var drop_ticks: int = 42
## Alcance del barrido que busca una plataforma atravesable bajo la cadera (px).
@export var oneway_probe_length: float = 300.0
## Viniendo de abajo, la plataforma se vuelve solida cuando el cuerpo entero esta por encima (con esta holgura)...
@export var oneway_rest_tolerance: float = 3.0
## ...y una vez solida solo se suelta si el cuerpo queda mas de esto por debajo de su parte superior.
@export var oneway_release_depth: float = 24.0

@export_group("Carrera")
## Velocidad de carrera (px/s) con el mando a fondo.
@export var run_speed: float = 420.0
## Por debajo de este valor del mando (0..1) no se mueve.
@export var move_deadzone: float = 0.2
## Longitud de una zancada (px): la cadencia del ciclo de piernas es velocidad / zancada...
@export var run_stride: float = 70.0
## ...limitada entre estos valores (zancadas por segundo).
@export var run_cadence_min: float = 0.8
@export var run_cadence_max: float = 2.4

@export_group("Cuerpo")
## Cuanto baja el hombro respecto al extremo superior del pecho (px).
@export var shoulder_drop: float = 2.0
@export var max_linear_speed: float = 3250.0
@export var max_angular_speed: float = 40.0

@export_group("Knockback y aturdimiento")
## Tope de la velocidad de lanzamiento (px/s). Por debajo del tope de seguridad de cada cuerpo.
@export var max_launch_speed: float = 2600.0
## Parte de la velocidad que llevaba el stickman que se conserva al ser lanzado.
@export var knockback_carry: float = 0.2
## Giro (rad/s) que se da al torso al ser lanzado.
@export var knockback_spin: float = 6.0
## Extra de velocidad (fraccion del lanzamiento) para el cuerpo mas cercano al punto de impacto.
@export var knockback_hit_bonus: float = 0.15
## Un lanzamiento hacia abajo a un stickman que esta en el suelo sale hacia arriba con esta fraccion.
@export var knockback_ground_bounce: float = 0.8
## Empujon (px/s) que recibe el pecho en un flinch (un golpe que no lanza); la cadera recibe el
## contrario, asi que el personaje se dobla sin desplazarse. Era 45 cuando el flinch dejaba el cuerpo
## flojo; ahora el cuerpo sigue sosteniendose y hace falta mas para que el pecho se incline lo mismo
## (0.11 rad; el tope de las pruebas es 0.15).
@export var flinch_recoil_speed: float = 360.0
## Velocidad (px/s) con la que salen los antebrazos en un flinch, hacia el lado contrario al pecho.
@export var flinch_arm_fling_speed: float = 150.0
## Fuerza de los musculos de las articulaciones (cuello, hombros, codos, rodillas) mientras dura el
## aturdimiento de un lanzamiento: lo justo para que el cuerpo se encoja hacia PoseLibrary.TUMBLE sin
## dejar de ser un trapo. Era 0.02 cuando tambien decidia si el aturdido se tenia de pie; de eso se
## encarga ahora `hitstun_upright_strength`.
@export var hitstun_strength: float = 0.15
## Fuerza, mientras dura el aturdimiento de un lanzamiento fuerte, de lo que mantiene derecho al
## stickman: los musculos en espacio mundo (pecho, cadera, muslos) y la fuerza de sosten. Con 0 el
## cuerpo gira y cae como un trapo; con 0.02 (lo de antes) volaba derecho y caia de pie (4e).
@export var hitstun_upright_strength: float = 0.0
## Lo mismo para un lanzamiento flojo: a `limp_min_speed` px/s o menos el aturdido se queda con esta
## fuerza para mantenerse derecho (se tambalea de pie); de ahi baja hasta `hitstun_upright_strength`
## en un lanzamiento a `limp_full_speed` px/s o mas (cae al suelo). El golpe fuerte lanza a mas de
## 220 px/s ya al 0 %: tumba siempre. Un jab lanza a 118 px/s al 10 % y a 225 al 150 %.
@export var hitstun_light_upright: float = 0.06
@export var limp_min_speed: float = 110.0
@export var limp_full_speed: float = 220.0
## Ticks que tarda la fuerza en volver a la normal al terminar el aturdimiento de un lanzamiento que
## lo dejo flojo del todo: tiene que levantarse del suelo (0.6 s; eran 30 y salia despedido)...
@export var hitstun_recover_ticks: int = 72
## ...y los que tarda tras uno que solo lo hizo tambalearse (entre los dos se interpola).
@export var hitstun_light_recover_ticks: int = 30
## Mientras se recupera de un lanzamiento, el error angular de cada musculo se satura a este valor
## (rad) en vez de a `muscle_max_error`: limita lo deprisa que el cuerpo vuelve a su pose (unos 3 rad/s).
## Con 1 rad el pecho giraba a mas de 15 rad/s y algun cuerpo llegaba a 1567 px/s (medido en 4e). En
## la segunda mitad de la recuperacion sube hasta el normal.
@export var recover_max_error: float = 0.15
## Tope (px/s^2) del freno horizontal justo al acabar el aturdimiento de un lanzamiento; sube en rampa
## hasta `move_accel_ground` durante la recuperacion.
@export var recover_brake_accel: float = 1000.0

@export_group("Ataques")
## Durante la pose de golpe, la frecuencia de los musculos del brazo que golpea se multiplica por
## esto. Con 1 (5 Hz, su valor en reposo) el hombro gira 2.5 grados por tick y el golpe se detecta
## con el brazo a medio camino; con 3 gira 5 grados por tick y llega estirado a los ticks activos
## (medido en 4c). Solo afecta a ese brazo y solo mientras golpea.
@export var attack_muscle_speed: float = 3.0
## Frecuencia (Hz) y amortiguamiento relativo de los musculos del brazo que golpea mientras dura la
## pose de golpe, antes de multiplicar por `attack_muscle_speed`. Son los que tenia el brazo en 4c
## (5 Hz, critico): el golpe no depende de lo blando que este el brazo en reposo, ni de la blandura.
@export var attack_muscle_freq_hz: float = 5.0
@export var attack_muscle_zeta: float = 1.0
## Ticks, despues de acabar un ataque, en los que los dos brazos siguen con esos musculos (sin
## multiplicar): vuelven a su sitio sin oscilar antes de volver a ser blandos.
@export var attack_firm_ticks: int = 40

@export_group("Dibujo")
## Solo afecta a como se ve (StickmanView/LimbPath): ni cuerpos, ni colisiones, ni articulaciones.
## Grosor del trazo de brazos, piernas y torso (px). Un cuarto de la cabeza dibujada, mas o menos.
@export var line_width: float = 4.4
## Radio de la cabeza dibujada (px). La fisica sigue usando `radii`: la cabeza dibujada es mas
## pequena que la que choca (10 px).
@export var head_draw_radius: float = 8.6
## Suavizado de los dobleces (codo, rodilla, cintura): px de cada lado de la articulacion en los que
## la linea se redondea (0 = esquina viva) y puntos con que se traza cada doblez. La curva pasa a
## menos de la mitad de `limb_corner_px` de la articulacion.
@export var limb_corner_px: float = 5.0
@export var limb_corner_steps: int = 4
## Cuanto mas oscuros van los miembros del lado lejano (0 = igual que el resto: color plano).
@export var far_side_darken: float = 0.0
## Valor del canal mas fuerte del color con que se dibuja el cuerpo (0..1). Define el halo del glow
## global, que solo recoge lo que pasa de FxRig.GLOW_THRESHOLD: a 1.0 el halo era fuerte; cerca de
## 0.8 casi desaparece.
@export var draw_peak: float = 0.88


## Centro de cada segmento de pie, relativo al centro de la cadera.
func get_center_offsets() -> PackedVector2Array:
	var centers: PackedVector2Array = PackedVector2Array()
	centers.resize(Segment.COUNT)
	for joint: int in JOINT_COUNT:
		var child: int = JOINT_CHILD[joint]
		var pivot: Vector2 = _pivot_from(joint, centers)
		centers[child] = pivot + Vector2(0.0, JOINT_CHILD_DIR[joint] * bone_lengths[child] * 0.5)
	return centers


## Pivote de cada articulacion de pie, relativo al centro de la cadera.
func get_pivot_offsets() -> PackedVector2Array:
	var centers: PackedVector2Array = get_center_offsets()
	var pivots: PackedVector2Array = PackedVector2Array()
	pivots.resize(JOINT_COUNT)
	for joint: int in JOINT_COUNT:
		pivots[joint] = _pivot_from(joint, centers)
	return pivots


## Articulacion de la que cuelga un segmento, o -1 para la cadera (raiz).
func get_parent_joint(segment: int) -> int:
	return JOINT_CHILD.find(segment)


## Segmento padre de un segmento, o -1 para la cadera.
func get_parent_segment(segment: int) -> int:
	var joint: int = get_parent_joint(segment)
	return JOINT_PARENT[joint] if joint >= 0 else -1


## Signo que convierte "hacia delante positivo" en rotacion de Godot para un personaje que mira a la derecha.
## En Godot 2D la rotacion positiva es horaria: un hueso que cuelga hacia abajo va hacia delante con
## rotacion negativa, y uno que apunta hacia arriba (cadera, pecho, cabeza), con rotacion positiva.
func get_forward_sign(segment: int) -> float:
	var joint: int = get_parent_joint(segment)
	if joint < 0:
		return 1.0
	return -JOINT_CHILD_DIR[joint]


## Convierte un angulo objetivo en grados "hacia delante" a radianes de Godot. facing: +1 derecha, -1 izquierda.
func to_godot_angle(segment: int, forward_degrees: float, facing: int) -> float:
	return deg_to_rad(forward_degrees) * get_forward_sign(segment) * facing


## Rango permitido (x = minimo, y = maximo, en radianes de Godot) del angulo del hijo respecto al padre.
func get_limit_range(joint: int, facing: int) -> Vector2:
	var sign_value: float = get_forward_sign(JOINT_CHILD[joint]) * facing
	var low: float = deg_to_rad(limit_min_deg[joint])
	var high: float = deg_to_rad(limit_max_deg[joint])
	return Vector2(low, high) if sign_value > 0.0 else Vector2(-high, -low)


## Momento de inercia de un segmento respecto a su centro (capsula aproximada como varilla gruesa;
## la cabeza como disco). Se fija explicito para que no dependa del motor de fisicas.
func get_inertia(segment: int) -> float:
	var mass: float = masses[segment]
	var radius: float = radii[segment]
	if segment == Segment.Id.HEAD:
		return mass * radius * radius * 0.5
	var width: float = 2.0 * radius
	var height: float = capsule_heights[segment]
	return mass * (width * width + height * height) / 12.0


func get_total_mass() -> float:
	var total: float = 0.0
	for mass: float in masses:
		total += mass
	return total


## Altura de pie, de la planta del pie a la coronilla.
func get_total_height() -> float:
	var centers: PackedVector2Array = get_center_offsets()
	var top: float = INF
	var bottom: float = -INF
	for segment: int in Segment.COUNT:
		top = minf(top, centers[segment].y - bone_lengths[segment] * 0.5)
		bottom = maxf(bottom, centers[segment].y + bone_lengths[segment] * 0.5)
	return bottom - top


## Distancia del centro de la cadera a la planta del pie, de pie.
func get_hip_height() -> float:
	var centers: PackedVector2Array = get_center_offsets()
	return centers[Segment.Id.SHIN_NEAR].y + bone_lengths[Segment.Id.SHIN_NEAR] * 0.5


## Lista de problemas de la configuracion; vacia si es valida.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var arrays: Dictionary[String, PackedFloat32Array] = {
		"masses": masses,
		"bone_lengths": bone_lengths,
		"radii": radii,
		"capsule_heights": capsule_heights,
		"angular_damps": angular_damps,
		"frictions": frictions,
		"muscle_freqs_hz": muscle_freqs_hz,
		"muscle_zetas": muscle_zetas,
		"soft_strengths": soft_strengths,
		"soft_zeta_scales": soft_zeta_scales,
	}
	for key: String in arrays:
		if arrays[key].size() != Segment.COUNT:
			problems.append(
				"%s tiene %d valores; hacen falta %d" % [key, arrays[key].size(), Segment.COUNT]
			)
	if muscle_spaces.size() != Segment.COUNT:
		problems.append("muscle_spaces tiene %d valores" % muscle_spaces.size())
	if limit_min_deg.size() != JOINT_COUNT or limit_max_deg.size() != JOINT_COUNT:
		problems.append("los limites deben tener %d valores" % JOINT_COUNT)
	if not problems.is_empty():
		return problems
	for joint: int in JOINT_COUNT:
		if limit_min_deg[joint] > limit_max_deg[joint]:
			problems.append("%s: limite minimo mayor que el maximo" % JOINT_NAMES[joint])
	var lightest: float = INF
	var heaviest: float = 0.0
	for segment: int in Segment.COUNT:
		if masses[segment] <= 0.0 or bone_lengths[segment] <= 0.0 or radii[segment] <= 0.0:
			problems.append("%s tiene masa, largo o radio no positivo" % Segment.NAMES[segment])
		if segment != Segment.Id.HEAD and capsule_heights[segment] < 2.0 * radii[segment]:
			problems.append("%s: la capsula es mas corta que su diametro" % Segment.NAMES[segment])
		lightest = minf(lightest, masses[segment])
		heaviest = maxf(heaviest, masses[segment])
	for segment: int in Segment.COUNT:
		if soft_strengths[segment] < 0.0 or soft_strengths[segment] > MAX_SOFT_STRENGTH:
			problems.append(
				"soft_strengths de %s fuera de [0, %s]"
				% [Segment.NAMES[segment], MAX_SOFT_STRENGTH]
			)
		if soft_zeta_scales[segment] <= 0.0 or soft_zeta_scales[segment] > 1.0:
			problems.append("soft_zeta_scales de %s fuera de (0, 1]" % Segment.NAMES[segment])
		if muscle_zetas[segment] <= 0.0 or muscle_freqs_hz[segment] <= 0.0:
			problems.append("%s: frecuencia o amortiguamiento no positivo" % Segment.NAMES[segment])
	if soft_recover_ticks <= 0 or soft_hold_ticks < 0:
		problems.append("soft_recover_ticks debe ser positivo y soft_hold_ticks no negativo")
	if line_width <= 0.0 or head_draw_radius <= 0.0 or limb_corner_px < 0.0 or limb_corner_steps < 1:
		problems.append(
			"dibujo: grosor y radio positivos, esquina no negativa y 1 punto como minimo"
		)
	if far_side_darken < 0.0 or far_side_darken > 1.0 or draw_peak <= 0.0 or draw_peak > 1.0:
		problems.append("dibujo: far_side_darken fuera de [0, 1] o draw_peak fuera de (0, 1]")
	if recover_max_error <= 0.0 or stand_max_rise_error <= 0.0:
		problems.append("recover_max_error y stand_max_rise_error deben ser positivos")
	if attack_muscle_freq_hz <= 0.0 or attack_muscle_zeta <= 0.0:
		problems.append("attack_muscle_freq_hz y attack_muscle_zeta deben ser positivos")
	if not (attack_muscle_speed >= 1.0 and attack_muscle_speed <= MAX_ATTACK_MUSCLE_SPEED):
		problems.append(
			"attack_muscle_speed %s fuera de [1, %s]"
			% [attack_muscle_speed, MAX_ATTACK_MUSCLE_SPEED]
		)
	# Por encima de ~10:1 las articulaciones de Godot Physics se vuelven inestables; se disena para 5:1.
	if heaviest / lightest > 5.0 + 0.001:
		problems.append("ratio de masas %.1f:1; el maximo es 5:1" % (heaviest / lightest))
	return problems


func _pivot_from(joint: int, centers: PackedVector2Array) -> Vector2:
	var parent: int = JOINT_PARENT[joint]
	var offset: float = JOINT_PARENT_END[joint] * bone_lengths[parent] * 0.5
	offset += JOINT_USES_SHOULDER_DROP[joint] * shoulder_drop
	return centers[parent] + Vector2(0.0, offset)

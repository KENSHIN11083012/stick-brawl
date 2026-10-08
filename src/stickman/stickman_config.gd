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
@export var muscle_freqs_hz: PackedFloat32Array = PackedFloat32Array(
	[6.0, 8.0, 7.0, 5.0, 5.0, 5.0, 5.0, 8.0, 8.0, 8.0, 8.0]
)
## Amortiguamiento relativo (1 = critico).
@export var muscle_zetas: PackedFloat32Array = PackedFloat32Array(
	[1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
)
## Parte de la amortiguacion que queda con la fuerza muscular a 0 (para que el ragdoll flojo no gire sin freno).
@export var muscle_base_damp: float = 0.15
## El error angular se satura a este valor (rad) para que un objetivo lejano no dispare el torque.
@export var muscle_max_error: float = 1.0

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
## Empujon (px/s) que reciben el pecho y la cabeza en un flinch (un golpe que no lanza); la cadera
## recibe el contrario, asi que el personaje se dobla sin desplazarse.
@export var flinch_recoil_speed: float = 45.0
## Fuerza muscular mientras dura el aturdimiento (0 = trapo, 1 = normal). Con 0.1 (el valor del plan) el
## stickman seguia de pie: el PD implicito sostiene la pose aunque se reduzca la ganancia. Con 0.02 se
## desploma (cadera a 10-28 px del suelo) y se levanta en menos de 1 s (medido en 1i).
@export var hitstun_strength: float = 0.02
## Ticks que tarda la fuerza en volver a la normal al terminar el aturdimiento (0.25 s).
@export var hitstun_recover_ticks: int = 30

@export_group("Ataques")
## Durante la pose de golpe, la frecuencia de los musculos del brazo que golpea se multiplica por
## esto. Con 1 (5 Hz, su valor en reposo) el hombro gira 2.5 grados por tick y el golpe se detecta
## con el brazo a medio camino; con 3 gira 5 grados por tick y llega estirado a los ticks activos
## (medido en 4c). Solo afecta a ese brazo y solo mientras golpea.
@export var attack_muscle_speed: float = 3.0

@export_group("Dibujo")
@export var line_width: float = 8.0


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

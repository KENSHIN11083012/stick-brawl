class_name LimbPath
extends RefCounted
## La geometria del dibujo del stickman, sin nodos: de una pose (33 numeros, ver StickmanView) saca
## la linea que sigue cada miembro. Un brazo es UNA linea del hombro a la mano que se dobla en el
## codo; una pierna, de la cadera al pie por la rodilla; el torso, de la cabeza a la cadera. Los
## huesos fisicos solo dicen donde estan las articulaciones: donde dos huesos no casan del todo (hasta
## unos px, el aflojado de las articulaciones) la linea pasa por el punto medio, asi no se ve el solape
## ni un escalon en el codo. Todo es dibujo: nada de esto toca cuerpos, colisiones ni red.

enum Limb {
	TORSO,
	ARM_NEAR,
	ARM_FAR,
	LEG_NEAR,
	LEG_FAR,
}

const COUNT: int = 5
const NAMES: Array[StringName] = [&"Torso", &"ArmNear", &"ArmFar", &"LegNear", &"LegFar"]
## Los miembros del lado lejano (los unicos que `far_side_darken` puede oscurecer).
const FAR_LIMBS: Array[int] = [Limb.ARM_FAR, Limb.LEG_FAR]
## El torso entra en la cabeza hasta esta parte de su radio (solapa sin que se note: mismo color).
const HEAD_OVERLAP: float = 0.85
## Un doblez no se redondea con mas de esta parte de cada hueso contiguo (dos dobleces seguidos no se pisan).
const MAX_CUT_FRACTION: float = 0.45
## Por debajo de este seno el doblez se considera recto y no se redondea.
const STRAIGHT_SINE: float = 0.03


## Extremo de un segmento en una pose: `end` = -1 el de arriba, +1 el de abajo (en reposo).
static func segment_end(
	pose: PackedFloat32Array,
	config: StickmanConfig,
	id: int,
	end: float,
) -> Vector2:
	var at: int = id * 3
	var half: float = config.bone_lengths[id] * 0.5
	return Vector2(pose[at], pose[at + 1]) + Vector2(0.0, end * half).rotated(pose[at + 2])


## La articulacion entre dos huesos: el punto medio entre el extremo de abajo del de arriba y el de
## arriba del de abajo.
static func joint_between(
	pose: PackedFloat32Array,
	config: StickmanConfig,
	upper: int,
	lower: int,
) -> Vector2:
	return (segment_end(pose, config, upper, 1.0) + segment_end(pose, config, lower, -1.0)) * 0.5


## Centro de la cabeza en una pose.
static func head_center(pose: PackedFloat32Array) -> Vector2:
	var at: int = Segment.Id.HEAD * 3
	return Vector2(pose[at], pose[at + 1])


## Los puntos por los que pasa un miembro, de la raiz a la punta, sin suavizar: hombro, codo y mano;
## cadera, rodilla y pie; o cabeza, cuello, cintura y cadera.
static func raw_path(
	pose: PackedFloat32Array,
	config: StickmanConfig,
	limb: int,
	head_radius: float,
) -> PackedVector2Array:
	var path: PackedVector2Array = PackedVector2Array()
	match limb:
		Limb.ARM_NEAR:
			_append_chain(path, pose, config, Segment.Id.UPPER_ARM_NEAR, Segment.Id.FOREARM_NEAR)
		Limb.ARM_FAR:
			_append_chain(path, pose, config, Segment.Id.UPPER_ARM_FAR, Segment.Id.FOREARM_FAR)
		Limb.LEG_NEAR:
			_append_chain(path, pose, config, Segment.Id.THIGH_NEAR, Segment.Id.SHIN_NEAR)
			# Las dos piernas nacen del mismo punto: el extremo de abajo de la cadera.
			path[0] = segment_end(pose, config, Segment.Id.HIP, 1.0)
		Limb.LEG_FAR:
			_append_chain(path, pose, config, Segment.Id.THIGH_FAR, Segment.Id.SHIN_FAR)
			path[0] = segment_end(pose, config, Segment.Id.HIP, 1.0)
		_:
			var neck: Vector2 = segment_end(pose, config, Segment.Id.CHEST, -1.0)
			var head: Vector2 = head_center(pose)
			var gap: float = head.distance_to(neck)
			path.append(head + (neck - head).normalized() * minf(head_radius * HEAD_OVERLAP, gap))
			path.append(neck)
			path.append(joint_between(pose, config, Segment.Id.CHEST, Segment.Id.HIP))
			path.append(segment_end(pose, config, Segment.Id.HIP, 1.0))
	return path


## Redondea los dobleces de una linea: en cada vertice interior sustituye la esquina por una curva
## (Bezier cuadratica con el vertice de punto de control) que empieza y acaba a `corner_px` de el, o
## a menos si los huesos son cortos. La curva roza el vertice a menos de `corner_px / 2`. Los
## extremos no se tocan. Con `corner_px` 0 devuelve la misma linea.
static func smooth(path: PackedVector2Array, corner_px: float, steps: int) -> PackedVector2Array:
	if path.size() < 3 or corner_px <= 0.0 or steps < 1:
		return path
	var result: PackedVector2Array = PackedVector2Array()
	result.append(path[0])
	for index: int in range(1, path.size() - 1):
		var at: Vector2 = path[index]
		var to_prev: Vector2 = path[index - 1] - at
		var to_next: Vector2 = path[index + 1] - at
		var reach: float = minf(to_prev.length(), to_next.length()) * MAX_CUT_FRACTION
		var cut: float = minf(corner_px, reach)
		if cut < 0.01:
			result.append(at)
			continue
		var back: Vector2 = to_prev.normalized()
		var ahead: Vector2 = to_next.normalized()
		if absf(back.cross(ahead)) < STRAIGHT_SINE and back.dot(ahead) < 0.0:
			result.append(at)
			continue
		var start: Vector2 = at + back * cut
		var stop: Vector2 = at + ahead * cut
		for step: int in steps + 1:
			var t: float = float(step) / steps
			result.append(start.lerp(at, t).lerp(at.lerp(stop, t), t))
	result.append(path[path.size() - 1])
	return result


## La linea ya suavizada de un miembro, lista para dibujar.
static func get_line(
	pose: PackedFloat32Array,
	config: StickmanConfig,
	limb: int,
) -> PackedVector2Array:
	return smooth(
		raw_path(pose, config, limb, config.head_draw_radius),
		config.limb_corner_px,
		config.limb_corner_steps,
	)


## Distancia de un punto a una linea (la polilinea entera).
static func distance_to_line(point: Vector2, line: PackedVector2Array) -> float:
	var best: float = INF
	for index: int in line.size() - 1:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
			point,
			line[index],
			line[index + 1],
		)
		best = minf(best, point.distance_to(closest))
	return best


## Brazo o pierna: el extremo de arriba del hueso de arriba, la articulacion y el extremo de abajo del
## hueso de abajo.
static func _append_chain(
	path: PackedVector2Array,
	pose: PackedFloat32Array,
	config: StickmanConfig,
	upper: int,
	lower: int,
) -> void:
	path.append(segment_end(pose, config, upper, -1.0))
	path.append(joint_between(pose, config, upper, lower))
	path.append(segment_end(pose, config, lower, 1.0))

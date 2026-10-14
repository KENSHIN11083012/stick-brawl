class_name SnapshotBuffer
extends RefCounted
## Ultimos snapshots recibidos de un jugador, ordenados por hora. El titere no muestra el ultimo que
## llego sino la pose de hace un rato (ver PuppetDriver), mezclando los dos snapshots que la rodean:
## asi el movimiento es continuo aunque los paquetes lleguen a saltos. Si no hay datos nuevos se
## mantiene la ultima pose; nunca se inventa movimiento.

enum State {
	## Todavia no llego ningun snapshot.
	EMPTY,
	## La hora pedida es anterior al primer snapshot (arranque): se da el primero tal cual.
	EARLY,
	## Caso normal: la hora pedida cae entre dos snapshots.
	INTERPOLATED,
	## La hora pedida es posterior al ultimo snapshot (faltan datos): se mantiene el ultimo.
	HELD,
}

## A 30 snapshots por segundo, algo mas de medio segundo de historia.
const CAPACITY: int = 16

var _times: Array[int] = []
var _snapshots: Array[RagdollCodec.Snapshot] = []


## Guarda un snapshot. `now_ms` es la hora de red actual de este proceso: sirve para reconstruir la
## hora completa a partir de los 16 bits que viajan. Devuelve false si es viejo o repetido.
func push(snapshot: RagdollCodec.Snapshot, now_ms: int) -> bool:
	var time: int = now_ms + RagdollCodec.time_diff_ms(snapshot.time_ms, now_ms)
	if not _times.is_empty() and time <= _times[-1]:
		return false
	_times.append(time)
	_snapshots.append(snapshot)
	if _times.size() > CAPACITY:
		_times.remove_at(0)
		_snapshots.remove_at(0)
	return true


func size() -> int:
	return _times.size()


func clear() -> void:
	_times.clear()
	_snapshots.clear()


## Hora completa (ms) del snapshot mas reciente, o -1 si no hay ninguno.
func get_newest_time_ms() -> int:
	return _times[-1] if not _times.is_empty() else -1


## Pose del snapshot mas reciente (la ultima que mando su dueno, sin retraso de interpolacion), o
## una vacia si no hay ninguno.
func get_newest_pose() -> PackedFloat32Array:
	return _snapshots[-1].pose if not _snapshots.is_empty() else PackedFloat32Array()


## Pose que corresponde a la hora de red `render_ms`.
func sample(render_ms: int) -> Sample:
	var result: Sample = Sample.new()
	if _times.is_empty():
		return result
	var last: int = _times.size() - 1
	if render_ms >= _times[last]:
		result.state = State.HELD if render_ms > _times[last] else State.INTERPOLATED
		result.pose = _snapshots[last].pose
		result.flags = _snapshots[last].flags
		result.shield_direction = _snapshots[last].shield_direction
		return result
	if render_ms <= _times[0]:
		result.state = State.EARLY if render_ms < _times[0] else State.INTERPOLATED
		result.pose = _snapshots[0].pose
		result.flags = _snapshots[0].flags
		result.shield_direction = _snapshots[0].shield_direction
		return result
	var index: int = last - 1
	while _times[index] > render_ms:
		index -= 1
	var from: RagdollCodec.Snapshot = _snapshots[index]
	var to: RagdollCodec.Snapshot = _snapshots[index + 1]
	var weight: float = float(render_ms - _times[index]) / float(_times[index + 1] - _times[index])
	result.state = State.INTERPOLATED
	# Las marcas y la direccion del escudo no se mezclan: valen las del snapshot mas cercano.
	result.flags = from.flags if weight < 0.5 else to.flags
	result.shield_direction = from.shield_direction if weight < 0.5 else to.shield_direction
	if from.teleport_seq != to.teleport_seq:
		# Entre los dos hubo un teletransporte: no se cruza el hueco, se salta al llegar la hora.
		result.pose = from.pose
	else:
		result.pose = _blend(from.pose, to.pose, weight)
	return result


static func _blend(
	from: PackedFloat32Array,
	to: PackedFloat32Array,
	weight: float,
) -> PackedFloat32Array:
	var pose: PackedFloat32Array = PackedFloat32Array()
	pose.resize(StickmanView.POSE_FLOATS)
	for id: int in Segment.COUNT:
		var at: int = id * 3
		pose[at] = lerpf(from[at], to[at], weight)
		pose[at + 1] = lerpf(from[at + 1], to[at + 1], weight)
		pose[at + 2] = lerp_angle(from[at + 2], to[at + 2], weight)
	return pose


class Sample:
	var state: State = State.EMPTY
	var pose: PackedFloat32Array = PackedFloat32Array()
	var flags: int = 0
	var shield_direction: int = 0

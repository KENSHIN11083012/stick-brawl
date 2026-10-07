class_name PuppetDriver
extends Node
## Mueve un titere con los snapshots que llegan de su dueno. Muestra la pose de hace INTERP_DELAY_MS:
## con ese margen casi siempre hay un snapshot anterior y otro posterior entre los que mezclar.
## Va en _process (una vez por frame dibujado), no en el tick de fisica.

const INTERP_DELAY_MS: int = 100

## Frames en los que faltaban datos y se mantuvo la ultima pose (sin contar el arranque).
var underrun_frames: int = 0
## Frames dibujados con datos (mezclados o mantenidos).
var rendered_frames: int = 0
## Snapshots aceptados (ni viejos ni repetidos).
var snapshots_applied: int = 0

var _target: StickmanPuppet = null
var _buffer: SnapshotBuffer = SnapshotBuffer.new()
var _render_ms: int = 0
var _state: SnapshotBuffer.State = SnapshotBuffer.State.EMPTY
var _flags: int = 0


## Crea el conductor de un titere y lo cuelga de el.
static func attach(target: StickmanPuppet) -> PuppetDriver:
	var driver: PuppetDriver = PuppetDriver.new()
	driver.name = "Driver"
	driver._target = target
	target.add_child(driver)
	return driver


func _process(_delta: float) -> void:
	_render_ms = NetManager.now_ms() - INTERP_DELAY_MS
	var sample: SnapshotBuffer.Sample = _buffer.sample(_render_ms)
	_state = sample.state
	if _state == SnapshotBuffer.State.EMPTY:
		return
	_flags = sample.flags
	_target.set_pose(sample.pose)
	if _state == SnapshotBuffer.State.HELD:
		underrun_frames += 1
	if _state != SnapshotBuffer.State.EARLY:
		rendered_frames += 1


## Entrega un snapshot recien llegado. Devuelve false si era viejo o repetido.
func push(snapshot: RagdollCodec.Snapshot) -> bool:
	if not _buffer.push(snapshot, NetManager.now_ms()):
		return false
	snapshots_applied += 1
	return true


## Porcentaje de los frames dibujados en los que faltaban datos (0 si aun no se dibujo ninguno).
func get_underrun_percent() -> float:
	if rendered_frames == 0:
		return 0.0
	return 100.0 * underrun_frames / rendered_frames


## Hora de red (ms) de la pose que se esta mostrando.
func get_render_ms() -> int:
	return _render_ms


func get_state() -> SnapshotBuffer.State:
	return _state


## Marcas del snapshot mostrado (RagdollCodec.Flag).
func has_flag(flag: int) -> bool:
	return _flags & flag != 0

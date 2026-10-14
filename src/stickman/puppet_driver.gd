class_name PuppetDriver
extends Node
## Mueve un titere con los snapshots que llegan de su dueno. Muestra la pose de hace un rato: con ese
## retraso casi siempre hay un snapshot anterior y otro posterior entre los que mezclar.
## El retraso lo decide InterpDelay segun lo tarde que llegan los snapshots de ESTE titere: 100 ms en
## una red buena, mas si el dueno esta lejos (hasta 300 ms). Cambia poco a poco y la hora mostrada
## nunca retrocede, asi que el titere no da tirones cuando el retraso se ajusta.
## Va en _process (una vez por frame dibujado), no en el tick de fisica.

## Si la hora que toca mostrar queda mas atras que esto, es que el reloj de red salto: se acepta.
const CLOCK_JUMP_MS: int = 500

## Frames en los que faltaban datos y se mantuvo la ultima pose (sin contar el arranque).
var underrun_frames: int = 0
## Frames dibujados con datos (mezclados o mantenidos).
var rendered_frames: int = 0
## Snapshots aceptados (ni viejos ni repetidos).
var snapshots_applied: int = 0

var _target: StickmanPuppet = null
var _buffer: SnapshotBuffer = SnapshotBuffer.new()
var _delay: InterpDelay = InterpDelay.new()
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


## Hora de red que toca mostrar: la pedida, salvo que quede por detras de la que ya se mostro
## (el retraso acaba de subir): entonces se espera en la anterior. Un salto grande hacia atras solo
## puede ser del reloj de red y se acepta.
static func next_render_ms(shown_ms: int, wanted_ms: int) -> int:
	if wanted_ms >= shown_ms or shown_ms - wanted_ms > CLOCK_JUMP_MS:
		return wanted_ms
	return shown_ms


func _process(_delta: float) -> void:
	var wanted_ms: int = NetManager.now_ms() - roundi(_delay.advance(Time.get_ticks_msec()))
	# Mientras no se haya mostrado ningun dato no hay nada que pueda retroceder.
	var showing: bool = (
		_state == SnapshotBuffer.State.INTERPOLATED or _state == SnapshotBuffer.State.HELD
	)
	_render_ms = next_render_ms(_render_ms, wanted_ms) if showing else wanted_ms
	var sample: SnapshotBuffer.Sample = _buffer.sample(_render_ms)
	_state = sample.state
	if _state == SnapshotBuffer.State.EMPTY:
		return
	_flags = sample.flags
	_target.set_pose(sample.pose)
	_target.set_flags(sample.flags)
	_target.set_shield_direction_byte(sample.shield_direction)
	if _state == SnapshotBuffer.State.HELD:
		underrun_frames += 1
	if _state != SnapshotBuffer.State.EARLY:
		rendered_frames += 1


## Entrega un snapshot recien llegado. Devuelve false si era viejo o repetido.
func push(snapshot: RagdollCodec.Snapshot) -> bool:
	var now_ms: int = NetManager.now_ms()
	if not _buffer.push(snapshot, now_ms):
		return false
	# Lo tarde que llego: de ahi sale cuanto retraso necesita este titere.
	_delay.add_sample(now_ms - _buffer.get_newest_time_ms(), Time.get_ticks_msec())
	snapshots_applied += 1
	return true


## Pose del ultimo snapshot que llego de su dueno, o una vacia si aun no llego ninguno. Es donde el
## dueno estaba hace un momento, no donde se dibuja el titere (eso va un retraso entero por detras):
## sirve para comprobar lo que el dueno dice de si mismo (de donde sale su disparo).
func get_newest_pose() -> PackedFloat32Array:
	return _buffer.get_newest_pose()


## Porcentaje de los frames dibujados en los que faltaban datos (0 si aun no se dibujo ninguno).
func get_underrun_percent() -> float:
	if rendered_frames == 0:
		return 0.0
	return 100.0 * underrun_frames / rendered_frames


## Hora de red (ms) de la pose que se esta mostrando.
func get_render_ms() -> int:
	return _render_ms


## Retraso de interpolacion que se esta aplicando (ms).
func get_delay_ms() -> int:
	return roundi(_delay.get_delay_ms())


## Retraso al que se dirige (ms): edad alta de los snapshots recientes mas el margen.
func get_delay_target_ms() -> int:
	return roundi(_delay.get_target_ms())


func get_state() -> SnapshotBuffer.State:
	return _state


## Marcas del snapshot mostrado (RagdollCodec.Flag).
func has_flag(flag: int) -> bool:
	return _flags & flag != 0

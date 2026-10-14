class_name PuppetDriver
extends Node
## Mueve un titere con los snapshots que llegan de su dueno. Muestra la pose de hace un rato: con ese
## retraso casi siempre hay un snapshot anterior y otro posterior entre los que mezclar.
## El retraso lo decide InterpDelay segun lo tarde que llegan los snapshots de ESTE titere: 100 ms en
## una red buena, mas si el dueno esta lejos (hasta 300 ms). Cambia poco a poco y la hora mostrada
## nunca retrocede, asi que el titere no da tirones cuando el retraso se ajusta.
## Va en _process (una vez por frame dibujado), no en el tick de fisica.
##
## Las piezas del nivel que se mueven (MechSurface) se dibujan a la hora de AHORA, no a la de hace
## un rato: un titere de pie en una plataforma se veria donde estaba ella entonces (flotando o
## hundido en un ascensor, resbalando en una que va de lado). Si la pose mostrada lo tiene en el
## suelo y bajo su cadera habia entonces una de esas piezas, se le suma lo que ella se ha movido
## desde esa hora (`carry`); al bajarse, ese desplazamiento se va en CARRY_SECONDS.

## Si la hora que toca mostrar queda mas atras que esto, es que el reloj de red salto: se acepta.
const CLOCK_JUMP_MS: int = 500
## Lo que tarda el desplazamiento por ir subido a una pieza movil en seguir a su valor (s).
const CARRY_SECONDS: float = 0.06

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
## Lo que se desplaza ahora la pose por ir subido a una pieza del nivel que se mueve (px).
var _carry: Vector2 = Vector2.ZERO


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


func _process(delta: float) -> void:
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
	_target.set_pose(_carried(sample, delta))
	_target.set_flags(sample.flags)
	_target.set_shield_direction_byte(sample.shield_direction)
	if _state == SnapshotBuffer.State.HELD:
		underrun_frames += 1
	if _state != SnapshotBuffer.State.EARLY:
		rendered_frames += 1


## La pose de la muestra, desplazada lo que se haya movido desde su hora la pieza movil que pisaba.
## Sin piezas moviles en el nivel (y sin desplazamiento pendiente) es la pose tal cual.
func _carried(sample: SnapshotBuffer.Sample, delta: float) -> PackedFloat32Array:
	var wanted: Vector2 = Vector2.ZERO
	if MechSurface.has_any() and sample.flags & RagdollCodec.Flag.GROUNDED != 0:
		var hip_at: int = Segment.Id.HIP * 3
		wanted = MechSurface.find_carry(
			Vector2(sample.pose[hip_at], sample.pose[hip_at + 1]),
			_render_ms - MatchState.start_time_ms,
		)
	if wanted == Vector2.ZERO and _carry == Vector2.ZERO:
		return sample.pose
	_carry = _carry.lerp(wanted, 1.0 - exp(-delta / CARRY_SECONDS))
	if wanted == Vector2.ZERO and _carry.length_squared() < 0.01:
		_carry = Vector2.ZERO
	var pose: PackedFloat32Array = sample.pose.duplicate()
	var index: int = 0
	while index + 1 < pose.size():
		pose[index] += _carry.x
		pose[index + 1] += _carry.y
		index += 3
	return pose


## Desplazamiento (px) que lleva ahora la pose por ir subido a una pieza del nivel que se mueve.
func get_carry() -> Vector2:
	return _carry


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

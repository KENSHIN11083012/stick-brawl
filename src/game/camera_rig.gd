class_name CameraRig
extends FixedCamera
## Camara del juego (el nodo CameraRig de Main). Tiene dos modos:
##   fijo    `frame(rect)` encuadra un rectangulo y la camara no se mueve: menu, lobby y escenarios
##           de prueba. Es el modo por defecto y hace exactamente lo que hacia FixedCamera.
##   grupo   sigue a todos los jugadores en juego (simulados y titeres, por su `get_center()`), con
##           margen, sin salirse de los limites del nivel y con movimiento suave. Sin ningun jugador
##           en juego vuelve al ultimo rectangulo pedido con `frame` (con el zoom dentro del rango).
## El modo grupo se enciende solo durante la partida (de la cuenta atras al fin de partida) y se
## apaga en el lobby y durante la carga. Bajo --scenario no se enciende solo: el escenario que lo
## quiera pone `group_enabled` o `auto_group`.
##
## Quien cuenta como "en juego": los hijos de World/Players que son Stickman o StickmanPuppet y
## estan dentro de los limites. Uno que acaba de desaparecer deja de contar en ese mismo tick; uno
## que salio de los limites (cayo y no reaparece) tambien.
##
## Sacudida: `add_trauma(cantidad)`; se aplica solo en `offset` (la posicion de la camara no cambia)
## y funciona en los dos modos. `shake_intensity` (0..1) es el ajuste del jugador.
##
## La camara se mueve en el tick de fisica, igual que los cuerpos: asi no tiemblan unos contra otros.

const ZOOM_MIN: float = 0.45
const ZOOM_MAX: float = 1.1
## Lo que la vista puede asomar fuera de la zona de muerte del nivel.
const LIMIT_MARGIN: float = 120.0
## Rapidez del muelle (1/s): la camara recorre el 90 % de un salto en unos 3.9 / omega segundos.
const POSITION_OMEGA: float = 8.0
const ZOOM_OMEGA: float = 6.0

## Modo grupo encendido. Al apagarlo, la camara vuelve de golpe al ultimo `frame`.
var group_enabled: bool = false:
	set = set_group_enabled
## El modo grupo sigue a la fase de la partida (ver wants_group).
var auto_group: bool = not CmdArgs.has_flag("scenario"):
	set = set_auto_group
## Escala de la sacudida elegida por el jugador: 0 = ninguna, 1 = entera.
var shake_intensity: float:
	get:
		return _shake.intensity
	set(value):
		_shake.intensity = value

var _framing: CameraFraming = CameraFraming.new()
var _shake: CameraShake = CameraShake.new()
## Ultimo rectangulo pedido con frame(); lo que se ve en modo grupo si no hay jugadores.
var _fixed_rect: Rect2 = Rect2()
var _limits: Rect2 = Rect2()
var _center: Vector2 = Vector2.ZERO
var _center_velocity: Vector2 = Vector2.ZERO
var _zoom: float = 1.0
var _zoom_velocity: float = 0.0
var _target_center: Vector2 = Vector2.ZERO
var _target_zoom: float = 1.0
var _tracked: int = 0
var _shake_px: Vector2 = Vector2.ZERO
var _players_root: Node = null


func _ready() -> void:
	_framing.zoom_min = ZOOM_MIN
	_framing.zoom_max = ZOOM_MAX
	_players_root = get_node_or_null("../World/Players")
	_sync_state()
	MatchState.phase_changed.connect(_on_phase_changed)


func _physics_process(delta: float) -> void:
	_step_shake(delta)
	if not group_enabled:
		return
	_update_target()
	var offset_from_target: Vector2 = _center - _target_center
	_center = _target_center + CameraFraming.spring_offset_2d(
		offset_from_target,
		_center_velocity,
		POSITION_OMEGA,
		delta,
	)
	_center_velocity = CameraFraming.spring_velocity_2d(
		offset_from_target,
		_center_velocity,
		POSITION_OMEGA,
		delta,
	)
	var zoom_from_target: float = _zoom - _target_zoom
	_zoom = _target_zoom + CameraFraming.spring_offset(
		zoom_from_target,
		_zoom_velocity,
		ZOOM_OMEGA,
		delta,
	)
	_zoom_velocity = CameraFraming.spring_velocity(
		zoom_from_target,
		_zoom_velocity,
		ZOOM_OMEGA,
		delta,
	)
	_apply_state()


## Las fases en las que la camara sigue a los jugadores: mientras estan en el nivel.
static func wants_group(phase: int) -> bool:
	return (
		phase == MatchState.Phase.COUNTDOWN or phase == MatchState.Phase.PLAYING
		or phase == MatchState.Phase.ROUND_END or phase == MatchState.Phase.MATCH_END
	)


## Encuadre fijo. En modo grupo no mueve la camara: solo cambia lo que se ve cuando no hay jugadores.
func frame(rect: Rect2) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	_fixed_rect = rect
	if group_enabled:
		return
	super.frame(rect)
	_sync_state()


## Nivel recien cargado: encuadre fijo en su zona de camara y limites en su zona de muerte.
func frame_level(level: Level) -> void:
	set_limits(level.blast_rect.grow(LIMIT_MARGIN))
	frame(level.get_camera_rect())


## Zona del mundo de la que la vista del modo grupo no se sale (y fuera de la cual un jugador ya no
## cuenta). Un Rect2 sin area quita los limites.
func set_limits(rect: Rect2) -> void:
	_limits = rect


func get_limits() -> Rect2:
	return _limits


func set_group_enabled(value: bool) -> void:
	if group_enabled == value:
		return
	group_enabled = value
	if value:
		# Sale de donde este la camara y va suave hacia el grupo; el zoom y la vista entran ya en
		# su rango y en los limites.
		_sync_state()
		_apply_state()
	elif _fixed_rect.has_area():
		super.frame(_fixed_rect)
		_sync_state()


func set_auto_group(value: bool) -> void:
	auto_group = value
	if value:
		group_enabled = wants_group(MatchState.phase)


## (Modo grupo) Coloca la camara ya en su sitio, sin recorrido: para un corte.
func snap_to_target() -> void:
	if not group_enabled:
		return
	_update_target()
	_center = _target_center
	_center_velocity = Vector2.ZERO
	_zoom = _target_zoom
	_zoom_velocity = 0.0
	_apply_state()


## Suma sacudida: 0..1, donde 1 es lo mas fuerte. Se va sola en CameraShake.decay_seconds.
func add_trauma(amount: float) -> void:
	_shake.add_trauma(amount)


func get_trauma() -> float:
	return _shake.get_trauma()


## Semilla del vaiven de la sacudida (para pruebas reproducibles).
func set_shake_seed(shake_seed: int) -> void:
	_shake.set_seed(shake_seed)


## La sacudida, por si hay que ajustar su fuerza maxima, duracion o frecuencia.
func get_shake() -> CameraShake:
	return _shake


## Desplazamiento de la sacudida ahora mismo, en pixeles de pantalla (`offset` es esto / zoom).
func get_shake_offset_px() -> Vector2:
	return _shake_px


## Trozo de mundo que se ve ahora mismo (sacudida incluida).
func get_view_rect() -> Rect2:
	return CameraFraming.view_rect(position + offset, zoom.x, get_viewport_rect().size)


## (Modo grupo) Jugadores que cuentan para el encuadre en el ultimo tick.
func get_tracked_count() -> int:
	return _tracked


## (Modo grupo) Hacia donde va la camara.
func get_target_center() -> Vector2:
	return _target_center


func get_target_zoom() -> float:
	return _target_zoom


func _step_shake(delta: float) -> void:
	_shake_px = _shake.step(delta)
	var wanted: Vector2 = _shake_px / zoom.x if _shake_px != Vector2.ZERO else Vector2.ZERO
	if offset != wanted:
		offset = wanted


## Calcula a donde tiene que ir la camara: el grupo, o el encuadre fijo si no hay nadie.
func _update_target() -> void:
	var screen: Vector2 = get_viewport_rect().size
	var points: PackedVector2Array = _collect_centers()
	_tracked = points.size()
	var box: Rect2 = _fixed_rect if points.is_empty() else _framing.box_of(points)
	if not box.has_area():
		# Ni jugadores ni encuadre fijo: se queda donde esta.
		_target_center = _center
		_target_zoom = clampf(_zoom, ZOOM_MIN, ZOOM_MAX)
		return
	_target_zoom = _framing.zoom_for(box.size, screen, _limits)
	_target_center = CameraFraming.clamp_center(box.get_center(), _target_zoom, screen, _limits)


func _collect_centers() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	if _players_root == null:
		return points
	var bounded: bool = _limits.has_area()
	for node: Node in _players_root.get_children():
		if node.is_queued_for_deletion():
			continue
		var center: Vector2 = Vector2.ZERO
		if node is Stickman:
			center = (node as Stickman).get_center()
		elif node is StickmanPuppet:
			center = (node as StickmanPuppet).get_center()
		else:
			continue
		if not center.is_finite() or (bounded and not _limits.has_point(center)):
			continue
		points.append(center)
	return points


## Pasa el estado suavizado a la camara, sin dejar que el zoom salga de su rango ni la vista de
## los limites (a medio camino entre dos encuadres validos puede asomar).
func _apply_state() -> void:
	var clamped_zoom: float = clampf(_zoom, ZOOM_MIN, ZOOM_MAX)
	if clamped_zoom != _zoom:
		_zoom = clamped_zoom
		_zoom_velocity = 0.0
	var clamped: Vector2 = CameraFraming.clamp_center(
		_center,
		_zoom,
		get_viewport_rect().size,
		_limits,
	)
	if clamped.x != _center.x:
		_center_velocity.x = 0.0
	if clamped.y != _center.y:
		_center_velocity.y = 0.0
	_center = clamped
	position = _center
	zoom = Vector2(_zoom, _zoom)


## El estado suavizado pasa a ser lo que la camara muestra ahora, parada.
func _sync_state() -> void:
	_center = position
	_center_velocity = Vector2.ZERO
	_zoom = zoom.x
	_zoom_velocity = 0.0
	_target_center = _center
	_target_zoom = _zoom


func _on_phase_changed(phase: int, _previous: int) -> void:
	if auto_group:
		group_enabled = wants_group(phase)

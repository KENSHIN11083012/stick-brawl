class_name EndingOverlay
extends Control
## El final oculto del lore (docs/LORE.md), mudo: en la sala del trono del Castillo, con los cuatro guardianes
## dormidos (el Portero, la Armadura Vacia, el Bufon y el propio Trono), Rojo entra con la corona, pasa entre
## ellos sin despertarlos y la deja por fin en su trono. Se arrodilla; la corona brilla. Entonces Amarillo
## aparece de un Blink junto al trono, la coge y sale corriendo, y Rojo sale detras. La pelea nunca acaba.
## Fundido a negro.
##
## Sale una vez al desbloquearse (10 victorias en este PC, LoreProgress) y despues se puede volver a ver con la
## corona de la sala local. Cualquier tecla, boton del raton o del mando la salta. Al acabar emite `closed` y
## se quita. Mientras esta abierta, los jugadores de este PC no reciben entrada (ArenaLobby).

signal closed

const DURATION: float = 15.0
## Fundido de entrada y de salida (s).
const FADE_IN: float = 0.8
const FADE_OUT_AT: float = 13.6

var _scene: EndingScene = null
var _shade: ColorRect = null
var _closing: bool = false


## La sala del trono, en coordenadas de pantalla (1920 x 1080).
class EndingScene:
	extends MuteScene

	const GROUND_Y: float = 860.0
	const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
	const WALL: Color = Color(0.06, 0.06, 0.1)
	const WALL_LOW: Color = Color(0.09, 0.08, 0.12)
	const FLOOR: Color = Color(0.12, 0.11, 0.14)
	const FLOOR_LINE: Color = Color(0.32, 0.3, 0.38)
	const COLUMN: Color = Color(0.1, 0.1, 0.15)
	const BANNER: Color = Color(0.36, 0.08, 0.1)
	const STONE: Color = Color(0.3, 0.31, 0.34)
	const STONE_DARK: Color = Color(0.2, 0.2, 0.23)
	const STEEL: Color = Color(0.46, 0.5, 0.56)
	const JESTER: Color = Color(0.45, 0.2, 0.5)
	const JESTER_TOO: Color = Color(0.85, 0.7, 0.15)
	const THRONE: Color = Color(0.5, 0.36, 0.14)
	const THRONE_DARK: Color = Color(0.32, 0.22, 0.08)
	const GLOW: Color = Color(1.0, 0.85, 0.35)
	## El trono, en el centro sobre su tarima, y donde queda la corona en el asiento.
	const THRONE_X: float = 960.0
	const DAIS_HEIGHT: float = 50.0
	const SEAT: Vector2 = Vector2(960.0, 700.0)
	## Cuando la corona queda en el trono y cuando aparece Amarillo.
	const PLACED_AT: float = 6.4
	const THIEF_AT: float = 9.6


	func _init() -> void:
		duration = EndingOverlay.DURATION
		figure_scale = 2.6


	func _compose() -> void:
		var red: int = add_actor(PlayerRegistry.COLORS[1])
		var yellow: int = add_actor(PlayerRegistry.COLORS[0])
		var floor_y: float = GROUND_Y
		var dais_y: float = GROUND_Y - DAIS_HEIGHT
		# Rojo entra con la corona en la mano, despacio, entre los guardianes dormidos.
		for step: int in 13:
			var at: float = 0.6 + step * 0.36
			var x: float = lerpf(-150.0, 820.0, step / 12.0)
			key(red, at, x, floor_y, 1, ScenePose.STAND if step % 2 == 0 else ScenePose.RUN_B)
		crown_in_hand(0.6, red)
		key(red, 5.4, 860.0, dais_y, 1, ScenePose.STAND)
		key(red, 6.0, 880.0, dais_y, 1, ScenePose.REACH_UP)
		crown_at(PLACED_AT, SEAT, 0.0, false)
		key(red, 6.8, 840.0, dais_y, 1, ScenePose.STAND)
		key(red, 7.4, 800.0, dais_y, 1, ScenePose.CROUCH)
		key(red, 9.9, 800.0, dais_y, 1, ScenePose.CROUCH)
		key(red, 10.2, 800.0, dais_y, 1, ScenePose.LOOK_UP)
		# Amarillo aparece de un Blink junto al trono, coge la corona y sale corriendo.
		key(yellow, 0.0, 1060.0, dais_y, -1, ScenePose.STAND).visible = false
		key(yellow, THIEF_AT, 1060.0, dais_y, -1, ScenePose.STAND).flash = true
		key(yellow, THIEF_AT + 0.3, 1020.0, dais_y, -1, ScenePose.REACH_UP)
		# La corona se queda quieta en el asiento hasta que Amarillo alarga la mano.
		crown_at(THIEF_AT + 0.3, SEAT, 0.0, false)
		crown_in_hand(THIEF_AT + 0.35, yellow)
		for step: int in 10:
			var at: float = THIEF_AT + 0.6 + step * 0.14
			var x: float = lerpf(1020.0, 2200.0, step / 9.0)
			key(yellow, at, x, floor_y, 1, ScenePose.RUN_A if step % 2 == 0 else ScenePose.RUN_B)
		# Y Rojo, detras.
		for step: int in 12:
			var at: float = 10.6 + step * 0.14
			var x: float = lerpf(800.0, 2200.0, step / 11.0)
			key(red, at, x, floor_y, 1, ScenePose.RUN_A if step % 2 == 0 else ScenePose.RUN_B)


	func _draw_backdrop() -> void:
		draw_rect(Rect2(Vector2.ZERO, Vector2(SCREEN.x, GROUND_Y)), WALL)
		draw_rect(Rect2(0.0, GROUND_Y * 0.55, SCREEN.x, GROUND_Y * 0.45), WALL_LOW)
		for x: float in [260.0, 640.0, 1280.0, 1660.0]:
			draw_rect(Rect2(x - 34.0, 120.0, 68.0, GROUND_Y - 120.0), COLUMN)
		# Estandartes sin letras, a los lados del trono.
		for x: float in [760.0, 1160.0]:
			draw_colored_polygon(
				PackedVector2Array(
					[
						Vector2(x - 40.0, 160.0),
						Vector2(x + 40.0, 160.0),
						Vector2(x + 40.0, 420.0),
						Vector2(x, 380.0),
						Vector2(x - 40.0, 420.0),
					]
				),
				BANNER,
			)
		draw_rect(Rect2(0.0, GROUND_Y, SCREEN.x, SCREEN.y - GROUND_Y), FLOOR)
		draw_line(Vector2(0.0, GROUND_Y), Vector2(SCREEN.x, GROUND_Y), FLOOR_LINE, 4.0)
		var breathe: float = sin(time * 2.2)
		_draw_throne(breathe)
		_draw_doorkeeper(Vector2(330.0, GROUND_Y), breathe)
		_draw_armour(Vector2(560.0, GROUND_Y), breathe)
		_draw_jester(Vector2(1400.0, GROUND_Y), breathe)
		# La corona en el trono brilla mientras esta ahi.
		if time >= PLACED_AT and time < THIEF_AT + 0.35:
			var glow: float = clampf((time - PLACED_AT) / 1.0, 0.0, 1.0)
			for ray: int in 8:
				var direction: Vector2 = Vector2.from_angle(TAU * ray / 8.0 + time * 0.4)
				draw_line(
					SEAT + direction * 30.0,
					SEAT + direction * (70.0 + 20.0 * glow),
					Color(GLOW, 0.5 * glow),
					4.0,
				)


	## El Trono: el respaldo con dos ojos cerrados tallados (duerme), el asiento y la tarima.
	func _draw_throne(breathe: float) -> void:
		var dais: Rect2 = Rect2(THRONE_X - 220.0, GROUND_Y - DAIS_HEIGHT, 440.0, DAIS_HEIGHT)
		draw_rect(dais, STONE_DARK)
		var lift: float = breathe * 3.0
		draw_rect(Rect2(THRONE_X - 80.0, 430.0 - lift, 160.0, 290.0 + lift), THRONE)
		draw_rect(Rect2(THRONE_X - 110.0, SEAT.y + 8.0, 220.0, 40.0), THRONE_DARK)
		for eye: float in [-30.0, 30.0]:
			draw_arc(
				Vector2(THRONE_X + eye, 520.0 - lift),
				16.0,
				0.2,
				PI - 0.2,
				8,
				THRONE_DARK,
				5.0,
			)


	## El Portero: un gigante de piedra sentado, con los ojos cerrados.
	func _draw_doorkeeper(base: Vector2, breathe: float) -> void:
		var lift: float = breathe * 4.0
		draw_rect(Rect2(base.x - 90.0, base.y - 260.0 - lift, 180.0, 260.0 + lift), STONE)
		draw_circle(base + Vector2(0.0, -320.0 - lift), 70.0, STONE)
		for eye: float in [-24.0, 24.0]:
			draw_line(
				base + Vector2(eye - 12.0, -322.0 - lift),
				base + Vector2(eye + 12.0, -322.0 - lift),
				STONE_DARK,
				5.0,
			)


	## La Armadura Vacia: casco con la visera bajada y la espada apoyada.
	func _draw_armour(base: Vector2, breathe: float) -> void:
		var tilt: float = breathe * 0.03
		draw_set_transform(base, tilt, Vector2.ONE)
		draw_rect(Rect2(-45.0, -240.0, 90.0, 160.0), STEEL)
		draw_rect(Rect2(-35.0, -80.0, 25.0, 80.0), STEEL)
		draw_rect(Rect2(10.0, -80.0, 25.0, 80.0), STEEL)
		draw_rect(Rect2(-32.0, -300.0, 64.0, 60.0), STEEL)
		draw_line(Vector2(-22.0, -272.0), Vector2(22.0, -272.0), STONE_DARK, 4.0)
		draw_line(Vector2(70.0, -220.0), Vector2(70.0, 0.0), STEEL, 6.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


	## El Bufon: sentado, con el gorro de cascabeles caido.
	func _draw_jester(base: Vector2, breathe: float) -> void:
		var lift: float = breathe * 3.0
		draw_rect(Rect2(base.x - 50.0, base.y - 120.0 - lift, 100.0, 120.0 + lift), JESTER)
		draw_circle(base + Vector2(0.0, -150.0 - lift), 36.0, JESTER_TOO)
		draw_colored_polygon(
			PackedVector2Array(
				[
					base + Vector2(-36.0, -176.0 - lift),
					base + Vector2(36.0, -176.0 - lift),
					base + Vector2(70.0, -150.0 - lift),
				]
			),
			JESTER,
		)
		draw_circle(base + Vector2(74.0, -146.0 - lift), 9.0, JESTER_TOO)


func _init() -> void:
	name = "EndingOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_scene = EndingScene.new()
	_scene.name = "Scene"
	add_child(_scene)
	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.color = Color(0.0, 0.0, 0.0, 1.0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_scene.finished.connect(_close)


func _ready() -> void:
	_scene.play()


func _process(_delta: float) -> void:
	var t: float = _scene.time
	var dark: float = maxf(
		1.0 - clampf(t / FADE_IN, 0.0, 1.0),
		clampf((t - FADE_OUT_AT) / (DURATION - FADE_OUT_AT), 0.0, 1.0),
	)
	_shade.color.a = dark
	# Las figuras se dibujan encima de todo (top_level): el fundido las apaga a ellas tambien.
	_scene.set_tint(Color(1.0, 1.0, 1.0, 1.0 - dark))


func _input(event: InputEvent) -> void:
	if _closing:
		return
	var pressed: bool = (
		(
			event is InputEventKey and (event as InputEventKey).pressed
			and not (event as InputEventKey).echo
		)
		or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed)
	)
	if pressed:
		get_viewport().set_input_as_handled()
		skip()


func skip() -> void:
	_scene.skip()


func get_scene() -> EndingScene:
	return _scene


func is_closing() -> bool:
	return _closing


func _close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	queue_free()

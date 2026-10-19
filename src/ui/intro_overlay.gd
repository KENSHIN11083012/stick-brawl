class_name IntroOverlay
extends Control
## La introduccion muda del juego (docs/LORE.md): la primera vez que se abre el juego, antes de la sala, unos
## 15 segundos sin una palabra. En el claro del Bosque cae del cielo la corona; llegan los cuatro clanes,
## cada uno a su manera (Amarillo aparece de un Blink, Rojo entra corriendo de frente, Verde llega el ultimo
## pisando fuerte y Azul se queda lejos esperando); se pegan por ella, Azul la recoge sin esfuerzo, Rojo se la
## quita de un golpe y la corona sale volando hacia arriba. Todos miran al cielo. Fundido al titulo.
##
## Cualquier tecla, boton del raton o del mando la salta. Al acabar (o al saltarla) emite `closed` y se quita.
## Quien la muestra decide cuando (ArenaLobby: la primera vez, con Settings.INTRO_SEEN). Mientras esta abierta,
## los jugadores de este PC no reciben entrada (la reparte ArenaLobby, como con los menus).

signal closed

const DURATION: float = 15.0
## Donde empieza el fundido al titulo y lo que dura.
const TITLE_AT: float = 12.8
const FADE_SECONDS: float = 0.8
const TITLE: String = "SUPER STICK BRAWL"

var _scene: IntroScene = null
var _title: Label = null
var _shade: ColorRect = null
var _closing: bool = false


## La escena: el claro del Bosque, en coordenadas de pantalla (1920 x 1080).
class IntroScene:
	extends MuteScene

	const GROUND_Y: float = 840.0
	const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
	const SKY_TOP: Color = Color(0.03, 0.04, 0.09)
	const SKY_LOW: Color = Color(0.07, 0.1, 0.16)
	const GROUND_COLOR: Color = Color(0.09, 0.14, 0.1)
	const GROUND_LINE: Color = Color(0.3, 0.42, 0.32)
	const TREE_COLOR: Color = Color(0.05, 0.09, 0.07)
	const CRATER_COLOR: Color = Color(0.16, 0.2, 0.14)
	const STEP: float = 0.14
	const HEAVY_STEP: float = 0.32
	const CROWN_SPOT: Vector2 = Vector2(960.0, 834.0)


	func _init() -> void:
		duration = IntroOverlay.DURATION
		figure_scale = 3.0


	func _compose() -> void:
		var yellow: int = add_actor(PlayerRegistry.COLORS[0])
		var red: int = add_actor(PlayerRegistry.COLORS[1])
		var green: int = add_actor(PlayerRegistry.COLORS[2])
		var blue: int = add_actor(PlayerRegistry.COLORS[3])
		# La corona cae del cielo en el claro (en linea recta) y bota un poco.
		crown_at(0.0, Vector2(CROWN_SPOT.x, -120.0), 2.0, false)
		crown_at(1.4, CROWN_SPOT, 0.0, true)
		crown_at(1.62, CROWN_SPOT + Vector2(0.0, -40.0), 0.0, false)
		crown_at(1.84, CROWN_SPOT)
		shake_at(1.4, 14.0, 0.4)
		# Amarillo: aparece de golpe (Blink) junto a la corona, la coge y se la llevan de un empujon.
		_hidden(yellow, 0.0, 700.0, 1)
		key(yellow, 3.0, 700.0, GROUND_Y, 1, ScenePose.STAND).flash = true
		key(yellow, 4.2, 700.0, GROUND_Y, 1, ScenePose.LOOK_UP)
		_hidden(yellow, 4.4, 700.0, 1)
		key(yellow, 4.55, 905.0, GROUND_Y, 1, ScenePose.CROUCH).flash = true
		key(yellow, 4.9, 905.0, GROUND_Y, 1, ScenePose.REACH_UP)
		crown_in_hand(4.9, yellow)
		key(yellow, 5.4, 905.0, GROUND_Y, 1, ScenePose.REACH_UP).flash = true
		key(yellow, 5.8, 720.0, GROUND_Y, 1, ScenePose.LIE)
		key(yellow, 10.6, 720.0, GROUND_Y, 1, ScenePose.LIE)
		key(yellow, 11.2, 720.0, GROUND_Y, 1, ScenePose.LOOK_UP)
		# Rojo: entra corriendo de frente, se lleva a Amarillo por delante y luego a Azul.
		_run(red, 2.2, 3.6, 2150.0, 1250.0, -1)
		key(red, 4.6, 1250.0, GROUND_Y, -1, ScenePose.STAND)
		_run(red, 4.7, 5.35, 1250.0, 960.0, -1)
		key(red, 5.4, 950.0, GROUND_Y, -1, ScenePose.PUNCH)
		key(red, 6.0, 950.0, GROUND_Y, -1, ScenePose.PUNCH)
		key(red, 6.3, 1010.0, GROUND_Y, -1, ScenePose.LIE)
		key(red, 9.2, 1010.0, GROUND_Y, 1, ScenePose.LIE)
		key(red, 9.5, 1010.0, GROUND_Y, 1, ScenePose.STAND)
		_run(red, 9.6, 10.3, 1010.0, 1400.0, 1)
		key(red, 10.4, 1410.0, GROUND_Y, 1, ScenePose.PUNCH)
		key(red, 11.4, 1410.0, GROUND_Y, 1, ScenePose.PUNCH)
		key(red, 11.8, 1410.0, GROUND_Y, 1, ScenePose.LOOK_UP)
		# Verde: llega el ultimo, pisando fuerte; su pisoton lo tira todo por los aires.
		_heavy_walk(green, 2.6, 5.6, -250.0, 560.0, 1)
		key(green, 5.8, 560.0, GROUND_Y, 1, ScenePose.STOMP)
		key(green, 6.0, 560.0, GROUND_Y, 1, ScenePose.STOMP).flash = true
		key(green, 6.3, 560.0, GROUND_Y, 1, ScenePose.STAND)
		key(green, 11.4, 560.0, GROUND_Y, 1, ScenePose.STAND)
		key(green, 11.8, 560.0, GROUND_Y, 1, ScenePose.LOOK_UP)
		shake_at(6.0, 22.0, 0.6)
		# Azul: el listillo. Se queda lejos mirando y recoge la corona cuando cae.
		_walk(blue, 3.0, 4.4, 2150.0, 1560.0, -1)
		key(blue, 4.5, 1560.0, GROUND_Y, -1, ScenePose.STAND)
		key(blue, 6.4, 1560.0, GROUND_Y, -1, ScenePose.LOOK_UP)
		_walk(blue, 6.5, 7.3, 1560.0, 1480.0, -1)
		key(blue, 7.4, 1480.0, GROUND_Y, -1, ScenePose.LOOK_UP)
		key(blue, 7.8, 1480.0, GROUND_Y, -1, ScenePose.CHEER)
		key(blue, 10.3, 1480.0, GROUND_Y, -1, ScenePose.CHEER)
		key(blue, 10.45, 1480.0, GROUND_Y, -1, ScenePose.CHEER).flash = true
		key(blue, 10.9, 1660.0, GROUND_Y, -1, ScenePose.LIE)
		key(blue, 11.6, 1660.0, GROUND_Y, -1, ScenePose.LIE)
		key(blue, 12.0, 1660.0, GROUND_Y, -1, ScenePose.LOOK_UP)
		# La corona: de la mano de Amarillo sale volando con el golpe de Rojo, sube y cae en la cabeza de
		# Azul; con el golpe de Rojo a Azul sale disparada hacia el cielo y no vuelve.
		crown_at(5.4, Vector2(940.0, 620.0), 6.0, true)
		crown_at(6.1, Vector2(1180.0, 260.0), 4.0, false)
		crown_on_head(7.4, blue)
		crown_at(10.45, Vector2(1490.0, 470.0), 9.0, false)
		crown_at(11.8, Vector2(1260.0, -160.0), 0.0, false)
		crown_hidden(12.0)


	func _draw_backdrop() -> void:
		var bands: int = 12
		for band: int in bands:
			var t: float = float(band) / float(bands - 1)
			var top: float = GROUND_Y * float(band) / float(bands)
			draw_rect(Rect2(0.0, top, SCREEN.x, GROUND_Y / bands + 1.0), SKY_TOP.lerp(SKY_LOW, t))
		# Los arboles del borde del claro.
		for tree: Vector3 in [
			Vector3(120.0, 360.0, 150.0),
			Vector3(330.0, 300.0, 120.0),
			Vector3(1640.0, 320.0, 130.0),
			Vector3(1830.0, 380.0, 160.0),
		]:
			var base: float = GROUND_Y
			draw_rect(Rect2(tree.x - 14.0, base - tree.y * 0.45, 28.0, tree.y * 0.45), TREE_COLOR)
			draw_colored_polygon(
				PackedVector2Array(
					[
						Vector2(tree.x, base - tree.y),
						Vector2(tree.x + tree.z * 0.5, base - tree.y * 0.3),
						Vector2(tree.x - tree.z * 0.5, base - tree.y * 0.3),
					]
				),
				TREE_COLOR,
			)
		draw_rect(Rect2(0.0, GROUND_Y, SCREEN.x, SCREEN.y - GROUND_Y), GROUND_COLOR)
		draw_line(Vector2(0.0, GROUND_Y), Vector2(SCREEN.x, GROUND_Y), GROUND_LINE, 4.0)
		# El hoyo que deja la corona al caer (se ve desde que cae).
		if time >= 1.4:
			draw_arc(
				CROWN_SPOT + Vector2(0.0, 12.0),
				46.0,
				PI * 1.05,
				TAU * 0.98,
				16,
				CRATER_COLOR,
				6.0,
			)


	## Escondido (aun no ha llegado, o se ha ido de un Blink).
	func _hidden(actor: int, at: float, x: float, facing: int) -> void:
		key(actor, at, x, GROUND_Y, facing, ScenePose.STAND).visible = false


	## Corre de `from_x` a `to_x` entre `start` y `end`, alternando las dos poses de carrera.
	func _run(
		actor: int,
		start: float,
		end: float,
		from_x: float,
		to_x: float,
		facing: int,
	) -> void:
		_stride(
			actor,
			start,
			end,
			from_x,
			to_x,
			facing,
			STEP,
			ScenePose.RUN_A,
			ScenePose.RUN_B,
			false,
		)


	func _walk(
		actor: int,
		start: float,
		end: float,
		from_x: float,
		to_x: float,
		facing: int,
	) -> void:
		_stride(
			actor,
			start,
			end,
			from_x,
			to_x,
			facing,
			STEP * 2.0,
			ScenePose.STAND,
			ScenePose.RUN_B,
			false,
		)


	## Andar pesado de Verde: cada paso un pisoton que hace temblar la escena.
	func _heavy_walk(
		actor: int,
		start: float,
		end: float,
		from_x: float,
		to_x: float,
		facing: int,
	) -> void:
		_stride(
			actor,
			start,
			end,
			from_x,
			to_x,
			facing,
			HEAVY_STEP,
			ScenePose.STAND,
			ScenePose.STOMP,
			true,
		)


	func _stride(
		actor: int,
		start: float,
		end: float,
		from_x: float,
		to_x: float,
		facing: int,
		step: float,
		first: StringName,
		second: StringName,
		thump: bool,
	) -> void:
		var count: int = maxi(1, int((end - start) / step))
		for index: int in count + 1:
			var t: float = float(index) / float(count)
			var at: float = lerpf(start, end, t)
			key(
				actor,
				at,
				lerpf(from_x, to_x, t),
				GROUND_Y,
				facing,
				first if index % 2 == 0 else second,
			)
			if thump and index % 2 == 1:
				shake_at(at, 6.0, 0.18)


func _init() -> void:
	name = "IntroOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_scene = IntroScene.new()
	_scene.name = "Scene"
	add_child(_scene)
	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.color = Color(0.0, 0.0, 0.0, 0.0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_title = UiTheme.make_title(TITLE)
	_title.name = "Title"
	_title.set_anchors_preset(Control.PRESET_CENTER)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(_title)
	_scene.finished.connect(_close)


func _ready() -> void:
	_scene.play()


func _process(_delta: float) -> void:
	var into_title: float = clampf((_scene.time - TITLE_AT) / FADE_SECONDS, 0.0, 1.0)
	_shade.color.a = into_title * 0.85
	_title.modulate.a = into_title
	# Las figuras se dibujan encima de todo (top_level): el fundido las apaga a ellas tambien.
	_scene.set_tint(Color(1.0, 1.0, 1.0, 1.0 - into_title * 0.85))
	_title.position = (size - _title.size) * 0.5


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


## Salta la introduccion (como cualquier tecla).
func skip() -> void:
	_scene.skip()


func get_scene() -> IntroScene:
	return _scene


func is_closing() -> bool:
	return _closing


func _close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	queue_free()

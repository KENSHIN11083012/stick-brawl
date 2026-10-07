class_name DebugOverlay
extends Label
## Texto de ayuda y estado del jugador para la escena de prueba. Solo escucha: no cambia nada del juego.

const HELP: String = "A / D  mover     W o Espacio  saltar (2 veces = salto aereo)     S + salto  bajar de plataforma\nK  golpe de prueba     R  reaparecer     F3  datos de red"
const FONT_SIZE: int = 26
const MARGIN: Vector2 = Vector2(32.0, 24.0)

var _target: Stickman = null


func _ready() -> void:
	position = MARGIN
	add_theme_font_size_override("font_size", FONT_SIZE)
	add_theme_color_override("font_color", Color(0.92, 0.92, 0.95))
	text = HELP


func set_target(stickman: Stickman) -> void:
	_target = stickman


func _process(_delta: float) -> void:
	if not is_instance_valid(_target):
		text = HELP
		return
	var velocity: Vector2 = _target.get_velocity()
	var state: String = "en el aire"
	if _target.is_stunned():
		state = "aturdido"
	elif _target.is_grounded():
		state = "en suelo"
	text = "%s\n\nvelocidad  %4d, %4d px/s     %s     %d fps" % [
		HELP,
		roundi(velocity.x),
		roundi(velocity.y),
		state,
		roundi(Engine.get_frames_per_second()),
	]

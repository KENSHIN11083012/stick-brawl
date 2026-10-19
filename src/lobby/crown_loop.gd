class_name CrownLoop
extends MuteScene
## El bucle mudo del lore en la pared del fondo de la sala local (docs/LORE.md): la idea de la introduccion en
## pequeno y repitiendose, como un mural que se mueve. La corona en el suelo; Amarillo aparece de un Blink y la
## coge, Rojo entra corriendo y se la quita de un golpe, Verde llega pisando fuerte y tira a todos, Azul espera
## y la recoge, y Rojo vuelve a por ella. Se funde al acabar y empieza otra vez.
##
## Coordenadas: el suelo del mural es y = 0 y la corona empieza en x = 0. Se ve tenue (TINT) y detras de los
## jugadores (BEHIND), sin tapar nada. Es solo decorado: no tiene cuerpos ni recibe entrada.

const LOOP_SECONDS: float = 9.0
const FADE_SECONDS: float = 0.4
const TINT: Color = Color(1.0, 1.0, 1.0, 0.38)
const BEHIND: int = -1
const LINE_HALF: float = 360.0
const LINE_COLOR: Color = Color(0.5, 0.56, 0.68, 0.25)


func _init() -> void:
	duration = LOOP_SECONDS
	looping = true
	figure_scale = 1.0


func _ready() -> void:
	super()
	z_index = BEHIND
	for index: int in get_actor_count():
		_actors[index].view.z_index = BEHIND
	play()


## Ademas de colocar todo, funde al principio y al final de cada vuelta.
func seek(at: float) -> void:
	super(at)
	var fade: float = minf(
		clampf(at / FADE_SECONDS, 0.0, 1.0),
		clampf((LOOP_SECONDS - at) / FADE_SECONDS, 0.0, 1.0),
	)
	set_tint(Color(TINT.r, TINT.g, TINT.b, TINT.a * fade))


func _compose() -> void:
	var yellow: int = add_actor(PlayerRegistry.COLORS[0])
	var red: int = add_actor(PlayerRegistry.COLORS[1])
	var green: int = add_actor(PlayerRegistry.COLORS[2])
	var blue: int = add_actor(PlayerRegistry.COLORS[3])
	crown_at(0.0, Vector2(0.0, -6.0))
	# Amarillo: aparece de un Blink junto a la corona y la coge.
	key(yellow, 0.0, -50.0, 0.0, 1, ScenePose.STAND).visible = false
	key(yellow, 0.8, -50.0, 0.0, 1, ScenePose.CROUCH).flash = true
	key(yellow, 1.1, -50.0, 0.0, 1, ScenePose.REACH_UP)
	crown_in_hand(1.1, yellow)
	key(yellow, 2.2, -50.0, 0.0, 1, ScenePose.REACH_UP).flash = true
	key(yellow, 2.5, -120.0, 0.0, 1, ScenePose.LIE)
	# Rojo: entra corriendo de frente y se la quita de un golpe; luego vuelve a por Azul.
	key(red, 0.0, 330.0, 0.0, -1, ScenePose.STAND)
	key(red, 1.3, 330.0, 0.0, -1, ScenePose.STAND)
	for step: int in 6:
		var at: float = 1.4 + step * 0.13
		key(
			red,
			at,
			lerpf(330.0, 10.0, step / 5.0),
			0.0,
			-1,
			ScenePose.RUN_A if step % 2 == 0 else ScenePose.RUN_B,
		)
	key(red, 2.2, 0.0, 0.0, -1, ScenePose.PUNCH)
	key(red, 3.3, 0.0, 0.0, -1, ScenePose.PUNCH)
	key(red, 3.5, 40.0, 0.0, -1, ScenePose.LIE)
	key(red, 5.6, 40.0, 0.0, 1, ScenePose.LIE)
	key(red, 5.9, 40.0, 0.0, 1, ScenePose.STAND)
	for step: int in 5:
		var at: float = 6.0 + step * 0.13
		key(
			red,
			at,
			lerpf(40.0, 190.0, step / 4.0),
			0.0,
			1,
			ScenePose.RUN_A if step % 2 == 0 else ScenePose.RUN_B,
		)
	key(red, 6.7, 195.0, 0.0, 1, ScenePose.PUNCH)
	# Verde: llega pisando fuerte y su pisoton tira a todos.
	key(green, 0.0, -330.0, 0.0, 1, ScenePose.STAND)
	for step: int in 7:
		var at: float = 1.6 + step * 0.25
		key(
			green,
			at,
			lerpf(-330.0, -170.0, step / 6.0),
			0.0,
			1,
			ScenePose.STOMP if step % 2 == 1 else ScenePose.STAND,
		)
	key(green, 3.3, -170.0, 0.0, 1, ScenePose.STOMP).flash = true
	key(green, 3.6, -170.0, 0.0, 1, ScenePose.STAND)
	shake_at(3.3, 5.0, 0.4)
	# Azul: espera lejos, recoge la corona cuando cae y se la quitan otra vez.
	key(blue, 0.0, 300.0, 0.0, -1, ScenePose.STAND)
	key(blue, 3.4, 300.0, 0.0, -1, ScenePose.LOOK_UP)
	key(blue, 4.4, 230.0, 0.0, -1, ScenePose.CHEER)
	key(blue, 6.6, 230.0, 0.0, -1, ScenePose.CHEER)
	key(blue, 6.75, 230.0, 0.0, -1, ScenePose.CHEER).flash = true
	key(blue, 7.1, 300.0, 0.0, -1, ScenePose.LIE)
	# La corona: de la mano de Amarillo vuela con el golpe de Rojo y la recoge Azul; con el siguiente golpe
	# vuelve al centro del mural, donde empieza la siguiente vuelta.
	crown_at(2.2, Vector2(-20.0, -80.0), 6.0)
	crown_at(3.3, Vector2(120.0, -210.0), 3.0, false)
	crown_on_head(4.4, blue)
	crown_at(6.75, Vector2(220.0, -120.0), 6.0)
	crown_at(8.2, Vector2(0.0, -6.0))


func _draw_backdrop() -> void:
	draw_line(Vector2(-LINE_HALF, 0.0), Vector2(LINE_HALF, 0.0), LINE_COLOR, 3.0)

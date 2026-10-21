class_name CrownLoop
extends MuteScene
## El bucle mudo del lore en la pared del fondo de la sala local (docs/LORE.md): la idea de la introduccion en
## pequeno y repitiendose, como un mural que se mueve. La corona en el suelo; Amarillo aparece de un Blink y la
## coge, Rojo entra corriendo y le da un punetazo (la corona sale volando), Verde pisa y su onda lanza a Rojo por
## los aires, la corona cae en la cabeza de Azul y Rojo, ya de pie, se la quita de otro golpe: sale disparada al
## cielo. Cada golpe toca de verdad. Se funde al acabar y empieza otra vez.
##
## Coordenadas: el suelo del mural es y = 0 y la corona empieza en x = 0. Se ve tenue (TINT) y detras de los
## jugadores (BEHIND), sin tapar nada. Es solo decorado: no tiene cuerpos ni recibe entrada.

const LOOP_SECONDS: float = 9.0
const FADE_SECONDS: float = 0.4
const TINT: Color = Color(1.0, 1.0, 1.0, 0.38)
const BEHIND: int = -1
const LINE_HALF: float = 360.0
const LINE_COLOR: Color = Color(0.5, 0.56, 0.68, 0.25)
## La historia (como la de la introduccion, en pequeno): donde esta cada uno y cuando pasa cada cosa.
const CROWN_REST: Vector2 = Vector2(0.0, -6.0)
const CROWN_APEX: Vector2 = Vector2(70.0, -150.0)
const YELLOW_X: float = -40.0
const RED_CATCH_X: float = 80.0
const RED_LANDS_X: float = 112.0
const GREEN_X: float = -300.0
const STOMP_LANDS: float = 3.05
const WAVE_HITS: float = 3.35
const BLUE_X: float = 205.0
const CROWN_ON_BLUE: float = 4.0


func _init() -> void:
	duration = LOOP_SECONDS
	looping = true
	figure_scale = 1.0
	floor_y = 0.0


func _ready() -> void:
	super()
	z_index = BEHIND
	for index: int in get_actor_count():
		_actors[index].view.z_index = BEHIND
	# Los efectos, a la altura de las figuras (por encima de ellas y por detras de los jugadores).
	_fx_layer.z_index = 0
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
	var reach: float = get_punch_reach()
	crown_at(0.0, CROWN_REST)
	# Amarillo aparece de un Blink junto a la corona, la coge y da saltitos.
	key(yellow, 0.0, YELLOW_X, 0.0, 1, ScenePose.STAND).visible = false
	key(yellow, 0.5, YELLOW_X, 0.0, 1, ScenePose.STAND).flashing()
	impact(0.5, Vector2(YELLOW_X, -66.0), 0.7)
	key(yellow, 0.7, YELLOW_X, 0.0, 1, ScenePose.CROUCH)
	key(yellow, 0.85, YELLOW_X, 0.0, 1, ScenePose.CROUCH)
	crown_in_hand(0.85, yellow)
	key(yellow, 1.0, YELLOW_X, 0.0, 1, ScenePose.CHEER).flying(14.0)
	key(yellow, 1.25, YELLOW_X, 0.0, 1, ScenePose.CHEER)
	# Rojo entra corriendo, carga el puno y le da: Amarillo sale volando de espaldas.
	var red_at: float = YELLOW_X + reach
	_run(red, 0.4, 1.3, 330.0, red_at + 10.0, -1)
	var hit_one: float = act_punch(red, red_at, -1, 1.35)
	act_hit(hit_one, get_hand(red, hit_one), 0.9, 0.07, 14.0)
	var yellow_rest: float = act_knock_back(
		yellow,
		hit_one,
		YELLOW_X,
		1,
		-170.0,
		50.0,
		ScenePose.LIE,
	)
	crown_at(hit_one, get_hand(yellow, hit_one - 0.01), 9.0, false, Ease.OUT)
	crown_trail(hit_one, 0.5)
	crown_at(hit_one + 0.75, CROWN_APEX, 4.0, false, Ease.IN)
	crown_on_head(CROWN_ON_BLUE, blue)
	# Rojo sigue la corona y va debajo; Verde pisa y la onda lo lanza por los aires.
	key(red, hit_one + 0.45, red_at, 0.0, 1, ScenePose.LOOK_UP)
	_run(red, 2.3, 2.7, red_at, RED_CATCH_X, 1)
	key(red, 2.8, RED_CATCH_X, 0.0, 1, ScenePose.REACH_UP)
	key(red, WAVE_HITS - 0.02, RED_CATCH_X, 0.0, 1, ScenePose.REACH_UP)
	for step: int in 6:
		var at: float = 0.6 + step * 0.32
		key(green, at, lerpf(-380.0, GREEN_X, step / 5.0), 0.0, 1, _walk_pose(step))
	key(green, 2.65, GREEN_X, 0.0, 1, ScenePose.STOMP_WINDUP)
	key(green, STOMP_LANDS - 0.07, GREEN_X, 0.0, 1, ScenePose.STOMP_WINDUP).eased(
		Ease.LINEAR,
		Ease.IN,
	)
	key(green, STOMP_LANDS, GREEN_X, 0.0, 1, ScenePose.STOMP)
	key(green, STOMP_LANDS + 0.8, GREEN_X, 0.0, 1, ScenePose.STAND)
	var foot: Vector2 = Vector2(GREEN_X + 23.0, 0.0)
	dust(STOMP_LANDS, foot, 1.6)
	shake_at(STOMP_LANDS, 6.0, 0.5)
	hitstop(STOMP_LANDS, 0.05)
	wave(STOMP_LANDS, WAVE_HITS - STOMP_LANDS, foot, Vector2(RED_CATCH_X - 10.0, 0.0))
	key(yellow, STOMP_LANDS + 0.06, yellow_rest, 0.0, 1, ScenePose.LIE).flying(11.0)
	key(yellow, STOMP_LANDS + 0.26, yellow_rest, 0.0, 1, ScenePose.LIE)
	act_hit(WAVE_HITS, Vector2(RED_CATCH_X - 7.0, -10.0), 0.8, 0.04, 12.0)
	act_flip_forward(red, WAVE_HITS, RED_CATCH_X, RED_LANDS_X, 125.0)
	# Azul llega andando, se pone debajo y le cae la corona en la cabeza.
	for step: int in 5:
		var at: float = 1.0 + step * 0.28
		key(blue, at, lerpf(380.0, BLUE_X + 30.0, step / 4.0), 0.0, -1, _walk_pose(step))
	key(blue, 2.4, BLUE_X + 30.0, 0.0, -1, ScenePose.LOOK_UP)
	key(blue, 3.4, BLUE_X + 30.0, 0.0, -1, ScenePose.WALK_A)
	key(blue, 3.7, BLUE_X, 0.0, -1, ScenePose.LOOK_UP)
	key(blue, CROWN_ON_BLUE, BLUE_X, 0.0, -1, ScenePose.LOOK_UP).flashing()
	key(blue, CROWN_ON_BLUE + 0.3, BLUE_X, 0.0, -1, ScenePose.CHEER).flying(10.0)
	key(blue, CROWN_ON_BLUE + 0.55, BLUE_X, 0.0, -1, ScenePose.CHEER)
	# Rojo se levanta y le da a Azul: la corona sale disparada al cielo.
	key(red, 4.5, RED_LANDS_X + 6.0, 0.0, 1, ScenePose.LIE_FRONT).turned(360.0)
	key(red, 4.85, RED_LANDS_X + 6.0, 0.0, 1, ScenePose.CROUCH).turned(360.0)
	key(red, 5.1, RED_LANDS_X + 6.0, 0.0, 1, ScenePose.STAND).turned(360.0)
	var red_second: float = BLUE_X - reach
	key(red, 5.3, red_second, 0.0, 1, ScenePose.WALK_A).turned(360.0)
	var hit_two: float = act_punch(red, red_second, 1, 5.4, 360.0)
	act_hit(hit_two, get_hand(red, hit_two), 1.2, 0.1, 20.0)
	act_knock_back(blue, hit_two, BLUE_X, -1, 340.0, 55.0, ScenePose.LIE)
	crown_at(hit_two, get_crown_point(hit_two - 0.01), 12.0, false, Ease.OUT)
	crown_trail(hit_two, 0.7)
	crown_at(hit_two + 0.7, Vector2(BLUE_X - 30.0, -260.0), 12.0, false)
	crown_hidden(hit_two + 0.72)
	twinkle(hit_two + 0.8, Vector2(BLUE_X - 30.0, -240.0), 0.7)
	# Todos miran al cielo hasta que se funde y vuelve a empezar.
	key(red, 7.0, red_second, 0.0, 1, ScenePose.LOOK_UP).turned(360.0)
	key(green, 7.1, GREEN_X, 0.0, 1, ScenePose.LOOK_UP)
	key(yellow, 6.9, yellow_rest, 0.0, 1, ScenePose.LIE)
	key(yellow, 7.4, yellow_rest, 0.0, 1, ScenePose.SIT_GROUND)
	key(blue, 7.2, 340.0 + 3.0, 0.0, -1, ScenePose.LIE)
	key(blue, 7.7, 340.0 + 3.0, 0.0, -1, ScenePose.SIT_GROUND)


## Carrera de `from_x` a `to_x` entre `start` y `end`, alternando las dos poses.
func _run(actor: int, start: float, end: float, from_x: float, to_x: float, facing: int) -> void:
	var steps: int = maxi(1, int((end - start) / 0.13))
	for step: int in steps + 1:
		var t: float = float(step) / float(steps)
		var pose: StringName = ScenePose.RUN_A if step % 2 == 0 else ScenePose.RUN_B
		key(actor, lerpf(start, end, t), lerpf(from_x, to_x, t), 0.0, facing, pose)


func _walk_pose(step: int) -> StringName:
	return ScenePose.WALK_A if step % 2 == 0 else ScenePose.WALK_B


func _draw_backdrop() -> void:
	draw_line(Vector2(-LINE_HALF, 0.0), Vector2(LINE_HALF, 0.0), LINE_COLOR, 3.0)

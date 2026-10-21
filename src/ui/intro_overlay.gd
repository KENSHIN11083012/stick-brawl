class_name IntroOverlay
extends Control
## La introduccion muda del juego (docs/LORE.md): la primera vez que se abre el juego, antes de la sala, unos
## 16 segundos sin una palabra, con camara (sigue la accion y se acerca a cada golpe) y camara lenta. En el claro
## del Bosque cae del cielo la corona. Amarillo aparece de un Blink y la coge; Rojo llega con su Embestida y
## Amarillo la esquiva con otro Blink; Rojo falla un punetazo y le mete un uppercut; Verde pisa y su onda lanza
## a Rojo por los aires; Azul, de lejos, frena a Verde con su Onda de choque y la corona le cae en la mano; Rojo
## le quita la corona de una Embestida y sale disparada al cielo. Todos miran arriba y salen corriendo tras
## ella, cada uno a su manera. Fundido al titulo.
##
## Cualquier tecla, boton del raton o del mando la salta. Al acabar (o al saltarla) emite `closed` y se quita.
## Quien la muestra decide cuando (ArenaLobby: la primera vez, con Settings.INTRO_SEEN). Mientras esta abierta,
## los jugadores de este PC no reciben entrada (la reparte ArenaLobby, como con los menus).

signal closed

const DURATION: float = 16.0
## Donde empieza el fundido al titulo y lo que dura.
const TITLE_AT: float = 13.8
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
	## Lo que se dibuja de escenario fuera de la pantalla por cada lado (la camara se mueve).
	const WIDE_MARGIN: float = 700.0
	const STARS: int = 90
	const STAR_COLOR: Color = Color(0.85, 0.88, 1.0)
	const MOON: Vector2 = Vector2(1480.0, 190.0)
	const MOON_RADIUS: float = 64.0
	const MOON_COLOR: Color = Color(0.9, 0.92, 0.84)
	const HILL_COLOR: Color = Color(0.07, 0.1, 0.15)
	const MIST_COLOR: Color = Color(0.6, 0.7, 0.85)
	const TREE_FAR_COLOR: Color = Color(0.045, 0.075, 0.08)
	const GRASS_COLOR: Color = Color(0.14, 0.24, 0.15)
	const FIREFLIES: int = 18
	const FIREFLY_COLOR: Color = Color(0.85, 1.0, 0.45)
	## La historia: donde esta cada uno y cuando pasa cada cosa (segundos de la escena; la camara lenta los
	## estira al verlos).
	const CROWN_LANDS: float = 1.4
	const YELLOW_X: float = 900.0
	const YELLOW_IN: float = 2.2
	const RED_DASH: float = 3.62
	const DODGE: float = 3.93
	const DODGE_X: float = 1180.0
	const RED_SKID_X: float = 560.0
	## El punetazo que falla (Amarillo se agacha) y el uppercut que no.
	const RED_MISS: float = 4.9
	const UPPER_HIT: float = 5.44
	const UPPER_GAP: float = 170.0
	## Paso adelante de Rojo al lanzar el uppercut.
	const UPPER_STEP: float = 85.0
	const YELLOW_LANDS_X: float = 1560.0
	const CROWN_APEX: Vector2 = Vector2(1250.0, 140.0)
	const RED_CATCH_X: float = 1200.0
	const GREEN_X: float = 380.0
	const STOMP_LANDS: float = 6.52
	const WAVE_HITS: float = 6.84
	const RED_LANDS_X: float = 1260.0
	const BLUE_X: float = 1820.0
	const SHOCK_AT: float = 7.25
	const SHOCK_HITS: float = 7.62
	const BLUE_CATCH: float = 7.95
	const DASH_HIT: float = 9.02
	## La Onda de choque de Azul y la Embestida de Rojo chocan en el aire.
	const CLASH: float = 8.92
	const BLUE_LANDS_X: float = 1900.0
	## Lo que se separan los pechos cuando la Embestida de Rojo llega a Azul.
	const DASH_GAP: float = 70.0
	const CHASE: float = 11.9


	func _init() -> void:
		duration = IntroOverlay.DURATION
		figure_scale = 3.0
		floor_y = GROUND_Y
		screen_center = SCREEN * 0.5
		plays_sounds = true
		draws_shadows = true
		crown_glows = true


	## La historia. Cada golpe toca de verdad (mark_contact) y quien cae, cae entero (mark_fall). Con
	## anticipacion, parones, camara lenta, zoom, imagenes fantasma, estelas, polvo y las cuatro habilidades.
	func _compose() -> void:
		var yellow: int = add_actor(PlayerRegistry.COLORS[0])
		var red: int = add_actor(PlayerRegistry.COLORS[1])
		var green: int = add_actor(PlayerRegistry.COLORS[2])
		var blue: int = add_actor(PlayerRegistry.COLORS[3])
		_crown_falls()
		_yellow_arrives(yellow)
		_red_dashes_and_misses(red, yellow)
		var red_x: float = DODGE_X - UPPER_GAP
		_uppercut(red, yellow, red_x)
		_green_stomps(green, red)
		_blue_shocks(blue, green)
		_red_dash_hits(red, blue)
		_everyone_chases(yellow, red, green, blue)
		_camera()


	## 1. La corona cae del cielo (la camara la sigue), golpea el suelo y bota.
	func _crown_falls() -> void:
		crown_at(0.0, Vector2(CROWN_SPOT.x - 60.0, -200.0), 2.0, false, Ease.IN)
		crown_trail(0.3, 1.1)
		crown_at(CROWN_LANDS, CROWN_SPOT, 0.0, true)
		crown_at(1.62, CROWN_SPOT + Vector2(0.0, -46.0), 0.0, false)
		crown_at(1.84, CROWN_SPOT)
		impact(CROWN_LANDS, CROWN_SPOT, 1.3)
		dust(CROWN_LANDS, CROWN_SPOT + Vector2(0.0, 6.0), 1.6)
		cracks(CROWN_LANDS, CROWN_SPOT + Vector2(0.0, 6.0), 2.0)
		shake_at(CROWN_LANDS, 18.0, 0.45)
		hitstop(CROWN_LANDS, 0.08)
		sound(0.5, SfxLibrary.PUNCH_WHOOSH, -8.0)
		sound(CROWN_LANDS, &"explosion_small")


	## 2. Amarillo aparece de un Blink, mira a todos lados, se agacha, la coge, salta y se burla.
	func _yellow_arrives(yellow: int) -> void:
		_hidden(yellow, 0.0, YELLOW_X, 1)
		key(yellow, YELLOW_IN, YELLOW_X, GROUND_Y, 1, ScenePose.STAND).flashing()
		blink(YELLOW_IN, Vector2(200.0, 640.0), Vector2(YELLOW_X, 640.0))
		sound(YELLOW_IN, AbilitySfx.BLINK)
		sound(3.05, &"weapon_pick")
		key(yellow, 2.36, YELLOW_X, GROUND_Y, -1, ScenePose.LOOK_UP)
		key(yellow, 2.5, YELLOW_X, GROUND_Y, 1, ScenePose.LOOK_UP)
		key(yellow, 2.62, YELLOW_X, GROUND_Y, -1, ScenePose.STAND)
		key(yellow, 2.76, YELLOW_X, GROUND_Y, 1, ScenePose.STAND)
		key(yellow, 2.92, YELLOW_X, GROUND_Y, 1, ScenePose.CROUCH)
		key(yellow, 3.05, YELLOW_X, GROUND_Y, 1, ScenePose.CROUCH)
		crown_in_hand(3.05, yellow)
		key(yellow, 3.2, YELLOW_X, GROUND_Y, 1, ScenePose.CHEER).flying(50.0)
		key(yellow, 3.45, YELLOW_X, GROUND_Y, 1, ScenePose.CHEER)
		key(yellow, DODGE - 0.12, YELLOW_X, GROUND_Y, 1, ScenePose.HURT)


	## 3. Rojo llega con su Embestida; Amarillo la esquiva con un Blink en el ultimo instante, Rojo se pasa de
	## largo derrapando y se da la vuelta. Amarillo, detras, se burla con la corona.
	func _red_dashes_and_misses(red: int, yellow: int) -> void:
		key(red, 0.0, 2300.0, GROUND_Y, -1, ScenePose.STAND)
		key(red, RED_DASH - 0.2, 2300.0, GROUND_Y, -1, ScenePose.SKID)
		key(red, RED_DASH, 2150.0, GROUND_Y, -1, ScenePose.DASH)
		key(red, RED_DASH + 0.4, 720.0, GROUND_Y, -1, ScenePose.DASH).eased(Ease.OUT, Ease.SMOOTH)
		ghosts(red, RED_DASH, 0.5)
		trail(red, RED_DASH, 0.45)
		sound(RED_DASH, AbilitySfx.DASH)
		sound(RED_DASH + 0.42, SfxLibrary.LAND)
		sound(DODGE, AbilitySfx.BLINK)
		key(red, RED_DASH + 0.6, RED_SKID_X, GROUND_Y, -1, ScenePose.SKID)
		dust(RED_DASH + 0.42, Vector2(700.0, GROUND_Y), 1.2)
		dust(RED_DASH + 0.58, Vector2(RED_SKID_X, GROUND_Y), 1.0)
		key(red, RED_DASH + 0.75, RED_SKID_X, GROUND_Y, -1, ScenePose.STAND)
		key(red, RED_DASH + 0.85, RED_SKID_X, GROUND_Y, 1, ScenePose.STAND)
		# Amarillo se va de un Blink justo antes y aparece detras, burlandose.
		key(yellow, DODGE, YELLOW_X, GROUND_Y, 1, ScenePose.CROUCH).visible = false
		crown_hidden(DODGE)
		key(yellow, DODGE + 0.09, DODGE_X, GROUND_Y, -1, ScenePose.STAND).flashing()
		crown_in_hand(DODGE + 0.09, yellow)
		blink(DODGE, Vector2(YELLOW_X, 640.0), Vector2(DODGE_X, 640.0))
		key(yellow, DODGE + 0.3, DODGE_X, GROUND_Y, -1, ScenePose.TAUNT)
		key(yellow, DODGE + 0.55, DODGE_X, GROUND_Y, -1, ScenePose.CHEER).flying(30.0)
		key(yellow, DODGE + 0.68, DODGE_X, GROUND_Y, -1, ScenePose.TAUNT)


	## 4. Rojo vuelve, le tira un punetazo que falla (Amarillo se echa atras) y, al enderezarse, un uppercut
	## en camara lenta: Amarillo sale volando y la corona salta por los aires.
	func _uppercut(red: int, yellow: int, red_x: float) -> void:
		# Vuelve a por Amarillo con otra Embestida corta.
		key(red, RED_DASH + 0.9, RED_SKID_X, GROUND_Y, 1, ScenePose.DASH)
		key(red, RED_MISS - 0.3, red_x, GROUND_Y, 1, ScenePose.DASH)
		ghosts(red, RED_DASH + 0.9, RED_MISS - 0.3 - RED_DASH - 0.9 + 0.1)
		sound(RED_DASH + 0.9, AbilitySfx.DASH, -4.0)
		# Combo: patada (Amarillo la salta), punetazo (se echa atras) y uppercut (entra).
		key(red, RED_MISS - 0.25, red_x, GROUND_Y, 1, ScenePose.STAND).eased(Ease.LINEAR, Ease.BACK)
		key(red, RED_MISS - 0.13, red_x, GROUND_Y, 1, ScenePose.KICK)
		key(red, RED_MISS - 0.04, red_x, GROUND_Y, 1, ScenePose.KICK)
		sound(RED_MISS - 0.2, SfxLibrary.PUNCH_WHOOSH)
		key(yellow, RED_MISS - 0.24, DODGE_X, GROUND_Y, -1, ScenePose.CROUCH)
		key(yellow, RED_MISS - 0.16, DODGE_X, GROUND_Y, -1, ScenePose.CHEER).flying(80.0)
		key(red, RED_MISS, red_x, GROUND_Y, 1, ScenePose.PUNCH_WINDUP).eased(Ease.LINEAR, Ease.BACK)
		key(red, RED_MISS + 0.14, red_x, GROUND_Y, 1, ScenePose.PUNCH)
		swoosh(red, RED_MISS + 0.05, 0.14)
		sound(RED_MISS + 0.06, SfxLibrary.PUNCH_WHOOSH)
		# Esquiva tipo Matrix: se echa hacia atras y el puno le pasa por encima.
		key(yellow, RED_MISS + 0.04, DODGE_X + 45.0, GROUND_Y, -1, ScenePose.SKID).turned(-50.0)
		key(yellow, RED_MISS + 0.32, DODGE_X + 45.0, GROUND_Y, -1, ScenePose.SKID).turned(-50.0)
		key(yellow, UPPER_HIT - 0.06, DODGE_X, GROUND_Y, -1, ScenePose.STAND)
		# El uppercut: se agacha (anticipacion) y sube el puno de golpe.
		key(red, UPPER_HIT - 0.24, red_x, GROUND_Y, 1, ScenePose.CROUCH).eased(Ease.LINEAR, Ease.IN)
		key(red, UPPER_HIT + 0.02, red_x + UPPER_STEP, GROUND_Y, 1, ScenePose.UPPERCUT)
		key(red, UPPER_HIT + 0.5, red_x + UPPER_STEP, GROUND_Y, 1, ScenePose.UPPERCUT)
		key(red, UPPER_HIT + 0.75, red_x + UPPER_STEP, GROUND_Y, 1, ScenePose.STAND)
		swoosh(red, UPPER_HIT - 0.12, 0.2)
		sound(UPPER_HIT - 0.1, SfxLibrary.PUNCH_WHOOSH)
		mark_contact(UPPER_HIT, red, yellow, Touch.HAND)
		act_hit(UPPER_HIT, get_hand(red, UPPER_HIT), 1.4, 0.06, 18.0)
		slowmo(UPPER_HIT - 0.02, 0.3, 0.25)
		speed_lines(UPPER_HIT - 0.02, 0.3, get_hand(red, UPPER_HIT))
		act_knock_back(yellow, UPPER_HIT, DODGE_X, -1, YELLOW_LANDS_X, 330.0, ScenePose.LIE)
		mark_fall(yellow, UPPER_HIT, UPPER_HIT + 0.9)
		crown_at(UPPER_HIT, get_hand(yellow, UPPER_HIT - 0.01), 10.0, false, Ease.OUT)
		crown_trail(UPPER_HIT, 0.6)
		crown_at(UPPER_HIT + 0.8, CROWN_APEX, 3.0, false, Ease.IN)
		# Rojo mira la corona y se pone debajo a cogerla.
		key(red, UPPER_HIT + 0.85, red_x + UPPER_STEP, GROUND_Y, 1, ScenePose.LOOK_UP)
		_walk(red, UPPER_HIT + 0.9, 6.25, red_x + UPPER_STEP, RED_CATCH_X, 1)
		key(red, 6.35, RED_CATCH_X, GROUND_Y, 1, ScenePose.REACH_UP)
		key(red, WAVE_HITS - 0.02, RED_CATCH_X, GROUND_Y, 1, ScenePose.REACH_UP)


	## 5. Verde llega pisando fuerte, levanta la rodilla y pisa: el suelo se agrieta y la onda corre hasta Rojo,
	## que sale volando dando una voltereta.
	func _green_stomps(green: int, red: int) -> void:
		_heavy_walk(green, 4.0, 5.9, -250.0, GREEN_X, 1)
		key(green, 6.0, GREEN_X, GROUND_Y, 1, ScenePose.STOMP_WINDUP).eased(Ease.LINEAR, Ease.OUT)
		key(green, STOMP_LANDS - 0.07, GREEN_X, GROUND_Y, 1, ScenePose.STOMP_WINDUP).eased(
			Ease.LINEAR,
			Ease.IN,
		)
		key(green, STOMP_LANDS, GREEN_X, GROUND_Y, 1, ScenePose.STOMP)
		key(green, STOMP_LANDS + 0.4, GREEN_X, GROUND_Y, 1, ScenePose.STOMP)
		var foot: Vector2 = Vector2(GREEN_X + 70.0, GROUND_Y)
		dust(STOMP_LANDS, foot, 1.8)
		cracks(STOMP_LANDS, foot, 3.0)
		sound(STOMP_LANDS, AbilitySfx.STOMP)
		shake_at(STOMP_LANDS, 26.0, 0.6)
		hitstop(STOMP_LANDS, 0.07)
		var front: Vector2 = Vector2(RED_CATCH_X - 20.0, GROUND_Y)
		wave(STOMP_LANDS, WAVE_HITS - STOMP_LANDS, foot, front)
		mark_contact(WAVE_HITS, green, red, Touch.WAVE, front)
		act_hit(WAVE_HITS, Vector2(RED_CATCH_X - 20.0, GROUND_Y - 30.0), 1.0, 0.05, 12.0)
		act_flip_forward(red, WAVE_HITS, RED_CATCH_X, RED_LANDS_X, 400.0)
		mark_fall(red, WAVE_HITS, WAVE_HITS + 1.1)
		# Verde va a por la corona.
		_heavy_walk(green, 7.0, 7.3, GREEN_X, GREEN_X + 180.0, 1)


	## 6. Azul, de brazos cruzados, lanza su Onda de choque a Verde: es tan pesado que solo derrapa hacia atras.
	## La corona le cae a Azul en la mano y se la pone.
	func _blue_shocks(blue: int, green: int) -> void:
		_walk(blue, 4.8, 6.2, 2200.0, BLUE_X, -1)
		key(blue, 6.3, BLUE_X, GROUND_Y, -1, ScenePose.CROSSED)
		key(blue, SHOCK_AT - 0.15, BLUE_X, GROUND_Y, -1, ScenePose.CROSSED)
		key(blue, SHOCK_AT, BLUE_X, GROUND_Y, -1, ScenePose.BLAST).eased(Ease.LINEAR, Ease.BACK)
		key(blue, SHOCK_AT + 0.35, BLUE_X, GROUND_Y, -1, ScenePose.BLAST)
		var green_x: float = GREEN_X + 180.0
		var palm: Vector2 = get_hand(blue, SHOCK_AT + 0.12)
		var target: Vector2 = Vector2(green_x, palm.y)
		shock(SHOCK_AT, SHOCK_HITS - SHOCK_AT, palm, target)
		sound(SHOCK_AT, AbilitySfx.WAVE)
		sound(SHOCK_HITS, SfxLibrary.HIT_LIGHT)
		sound(BLUE_CATCH, &"weapon_pick")
		mark_contact(SHOCK_HITS, blue, green, Touch.WAVE, target)
		impact(SHOCK_HITS, target, 0.9)
		shake_at(SHOCK_HITS, 8.0, 0.25)
		key(green, SHOCK_HITS - 0.01, green_x, GROUND_Y, 1, ScenePose.STAND)
		key(green, SHOCK_HITS + 0.05, green_x, GROUND_Y, 1, ScenePose.SKID).flashing()
		key(green, SHOCK_HITS + 0.4, green_x - 90.0, GROUND_Y, 1, ScenePose.SKID).eased(
			Ease.OUT,
			Ease.SMOOTH,
		)
		dust(SHOCK_HITS + 0.1, Vector2(green_x - 30.0, GROUND_Y), 1.0)
		dust(SHOCK_HITS + 0.35, Vector2(green_x - 80.0, GROUND_Y), 0.8)
		key(green, SHOCK_HITS + 0.7, green_x - 90.0, GROUND_Y, 1, ScenePose.STAND)
		# Mira a un lado y a otro: no entiende que le ha dado.
		key(green, SHOCK_HITS + 0.85, green_x - 90.0, GROUND_Y, -1, ScenePose.LOOK_UP)
		key(green, SHOCK_HITS + 1.05, green_x - 90.0, GROUND_Y, 1, ScenePose.STAND)
		key(green, SHOCK_HITS + 1.2, green_x - 90.0, GROUND_Y, -1, ScenePose.STAND)
		key(green, SHOCK_HITS + 1.4, green_x - 90.0, GROUND_Y, 1, ScenePose.STAND)
		# La corona baja hasta la mano de Azul.
		key(blue, BLUE_CATCH - 0.25, BLUE_X, GROUND_Y, -1, ScenePose.REACH_UP)
		crown_in_hand(BLUE_CATCH, blue)
		key(blue, BLUE_CATCH + 0.2, BLUE_X, GROUND_Y, -1, ScenePose.REACH_UP)
		crown_on_head(BLUE_CATCH + 0.35, blue)
		key(blue, BLUE_CATCH + 0.4, BLUE_X, GROUND_Y, -1, ScenePose.CROSSED).flashing()


	## 7. Rojo se levanta y le lanza a Azul su Embestida: el golpe mas fuerte, en camara lenta. La corona sale
	## disparada al cielo y se pierde con un brillo.
	func _red_dash_hits(red: int, blue: int) -> void:
		key(red, 8.1, RED_LANDS_X + 18.0, GROUND_Y, 1, ScenePose.LIE_FRONT).turned(360.0)
		key(red, 8.35, RED_LANDS_X + 18.0, GROUND_Y, 1, ScenePose.CROUCH).turned(360.0)
		key(red, 8.5, RED_LANDS_X + 18.0, GROUND_Y, 1, ScenePose.ANGRY).turned(360.0).flying(18.0)
		key(red, 8.58, RED_LANDS_X + 18.0, GROUND_Y, 1, ScenePose.ANGRY_B).turned(360.0).flying(
			18.0
		)
		key(red, 8.66, RED_LANDS_X + 18.0, GROUND_Y, 1, ScenePose.ANGRY).turned(360.0)
		key(red, 8.74, RED_LANDS_X + 18.0, GROUND_Y, 1, ScenePose.SKID).turned(360.0)
		key(red, 8.82, RED_LANDS_X + 30.0, GROUND_Y, 1, ScenePose.DASH).turned(360.0)
		var red_hit_x: float = BLUE_X - DASH_GAP
		key(red, DASH_HIT, red_hit_x, GROUND_Y, 1, ScenePose.DASH).turned(360.0)
		ghosts(red, 8.82, 0.35)
		trail(red, 8.82, 0.22)
		sound(8.82, AbilitySfx.DASH)
		sound(DASH_HIT, SfxLibrary.KO)
		mark_contact(DASH_HIT, red, blue, Touch.BODY)
		# Azul le lanza otra Onda de choque; chocan en el aire y Rojo la atraviesa.
		key(blue, CLASH - 0.32, BLUE_X, GROUND_Y, -1, ScenePose.CROSSED)
		key(blue, CLASH - 0.24, BLUE_X, GROUND_Y, -1, ScenePose.BLAST).eased(Ease.LINEAR, Ease.BACK)
		var meet: Vector2 = get_chest(red, CLASH) + Vector2(25.0, 0.0)
		shock(CLASH - 0.22, 0.22, get_hand(blue, CLASH - 0.1), meet)
		sound(CLASH - 0.22, AbilitySfx.WAVE)
		impact(CLASH, meet, 1.1)
		sound(CLASH, SfxLibrary.HIT_LIGHT)
		hitstop(CLASH, 0.05)
		shake_at(CLASH, 10.0, 0.2)
		key(blue, CLASH + 0.04, BLUE_X, GROUND_Y, -1, ScenePose.HURT)
		act_hit(DASH_HIT, get_chest(blue, DASH_HIT - 0.01) - Vector2(30.0, 0.0), 1.8, 0.1, 28.0)
		screen_flash(DASH_HIT, 0.2)
		slowmo(DASH_HIT - 0.02, 0.35, 0.2)
		speed_lines(DASH_HIT - 0.02, 0.35, get_chest(blue, DASH_HIT))
		act_knock_back(blue, DASH_HIT, BLUE_X, -1, BLUE_LANDS_X, 220.0, ScenePose.LIE)
		mark_fall(blue, DASH_HIT, DASH_HIT + 0.9)
		key(red, DASH_HIT + 0.2, red_hit_x + 40.0, GROUND_Y, 1, ScenePose.SKID).turned(360.0)
		dust(DASH_HIT + 0.15, Vector2(red_hit_x + 30.0, GROUND_Y), 1.0)
		key(red, DASH_HIT + 0.5, red_hit_x + 40.0, GROUND_Y, 1, ScenePose.STAND).turned(360.0)
		crown_at(DASH_HIT, get_crown_point(DASH_HIT - 0.01), 14.0, false, Ease.OUT)
		crown_trail(DASH_HIT, 0.9)
		crown_at(DASH_HIT + 0.85, Vector2(BLUE_X - 20.0, -320.0), 14.0, false)
		crown_hidden(DASH_HIT + 0.86)
		twinkle(DASH_HIT + 1.05, Vector2(BLUE_X - 30.0, 70.0), 0.8)
		sound(DASH_HIT + 1.05, SfxLibrary.UI_ACCEPT, -4.0)


	## 8. Silencio: todos miran al cielo. Luego salen corriendo tras ella, cada uno a su manera.
	func _everyone_chases(yellow: int, red: int, green: int, blue: int) -> void:
		var red_x: float = BLUE_X - DASH_GAP + 40.0
		var green_x: float = GREEN_X + 90.0
		var yellow_rest: float = YELLOW_LANDS_X + 24.0
		var blue_rest: float = BLUE_LANDS_X + 8.0
		key(red, 10.2, red_x, GROUND_Y, 1, ScenePose.LOOK_UP).turned(360.0)
		key(green, 10.2, green_x, GROUND_Y, 1, ScenePose.LOOK_UP)
		key(yellow, 10.0, yellow_rest, GROUND_Y, -1, ScenePose.LIE)
		key(yellow, 10.5, yellow_rest, GROUND_Y, -1, ScenePose.SIT_GROUND)
		key(blue, 10.2, blue_rest, GROUND_Y, -1, ScenePose.LIE)
		key(blue, 10.7, blue_rest, GROUND_Y, -1, ScenePose.SIT_GROUND)
		# Rojo busca: a un lado, al otro.
		key(red, 11.0, red_x, GROUND_Y, -1, ScenePose.STAND).turned(360.0)
		key(red, 11.35, red_x, GROUND_Y, 1, ScenePose.STAND).turned(360.0)
		key(red, 11.6, red_x, GROUND_Y, 1, ScenePose.LOOK_UP).turned(360.0)
		# Y salen todos detras de ella.
		key(yellow, CHASE - 0.2, yellow_rest, GROUND_Y, 1, ScenePose.STAND)
		key(yellow, CHASE, yellow_rest, GROUND_Y, 1, ScenePose.CROUCH).visible = false
		blink(CHASE, Vector2(yellow_rest, 640.0), Vector2(2150.0, 640.0))
		sound(CHASE, AbilitySfx.BLINK)
		sound(CHASE + 0.2, AbilitySfx.DASH)
		sound(IntroOverlay.TITLE_AT, SfxLibrary.ROUND_END)
		key(red, CHASE + 0.1, red_x, GROUND_Y, 1, ScenePose.SKID).turned(360.0)
		key(red, CHASE + 0.2, red_x + 20.0, GROUND_Y, 1, ScenePose.DASH).turned(360.0)
		key(red, CHASE + 0.5, 2400.0, GROUND_Y, 1, ScenePose.DASH).turned(360.0)
		ghosts(red, CHASE + 0.2, 0.35)
		_heavy_walk(green, CHASE + 0.15, CHASE + 1.6, green_x, 2300.0, 1)
		key(blue, CHASE + 0.3, blue_rest, GROUND_Y, 1, ScenePose.STAND)
		_walk(blue, CHASE + 0.6, CHASE + 1.9, blue_rest, 2250.0, 1)


	## La camara: sigue la caida de la corona, se acerca a cada golpe (de golpe, OUT) y vuelve a abrirse.
	func _camera() -> void:
		camera_at(0.0, Vector2(900.0, 300.0), 1.3)
		camera_at(1.25, Vector2(950.0, 700.0), 1.3, Ease.OUT)
		camera_at(CROWN_LANDS, Vector2(960.0, 740.0), 1.5)
		camera_at(1.85, Vector2(960.0, 540.0), 1.0)
		camera_at(2.2, Vector2(960.0, 540.0), 1.0)
		camera_at(2.55, Vector2(920.0, 650.0), 1.35)
		camera_at(RED_DASH - 0.05, Vector2(940.0, 650.0), 1.35)
		camera_at(RED_DASH + 0.15, Vector2(1100.0, 600.0), 1.1)
		camera_at(4.4, Vector2(900.0, 620.0), 1.15)
		camera_at(UPPER_HIT - 0.15, Vector2(1100.0, 640.0), 1.25, Ease.OUT)
		camera_at(UPPER_HIT, Vector2(1150.0, 600.0), 1.6)
		camera_at(UPPER_HIT + 0.4, Vector2(1250.0, 520.0), 1.15)
		camera_at(6.3, Vector2(900.0, 600.0), 1.05, Ease.OUT)
		camera_at(STOMP_LANDS, Vector2(880.0, 650.0), 1.15)
		camera_at(WAVE_HITS + 0.2, Vector2(1150.0, 560.0), 1.0)
		camera_at(SHOCK_AT, Vector2(1150.0, 580.0), 0.92)
		camera_at(SHOCK_HITS + 0.2, Vector2(1100.0, 580.0), 0.92)
		camera_at(BLUE_CATCH, Vector2(1500.0, 600.0), 1.15)
		camera_at(DASH_HIT - 0.2, Vector2(1580.0, 620.0), 1.2, Ease.OUT)
		camera_at(DASH_HIT, Vector2(1760.0, 600.0), 1.65)
		camera_at(DASH_HIT + 0.5, Vector2(1600.0, 500.0), 1.0)
		camera_at(10.0, Vector2(1450.0, 420.0), 0.95)
		camera_at(11.6, Vector2(1300.0, 540.0), 1.0)
		camera_at(13.5, Vector2(1100.0, 560.0), 1.0)


	## El fondo por capas, de lo mas lejano a lo mas cercano (cada una se mueve con la camara segun su
	## profundidad, get_layer_transform): el cielo con estrellas, la luna, las colinas, la niebla, dos filas de
	## pinos y las luciernagas.
	func _draw_backdrop() -> void:
		var left: float = -WIDE_MARGIN * 2.0
		var width: float = SCREEN.x + WIDE_MARGIN * 4.0
		draw_set_transform_matrix(get_layer_transform(0.0))
		var bands: int = 14
		for band: int in bands:
			var t: float = float(band) / float(bands - 1)
			var top: float = -WIDE_MARGIN + (GROUND_Y + WIDE_MARGIN) * float(band) / float(bands)
			var height: float = (GROUND_Y + WIDE_MARGIN) / bands + 1.0
			draw_rect(Rect2(left, top, width, height), SKY_TOP.lerp(SKY_LOW, t))
		draw_rect(Rect2(left, GROUND_Y, width, SCREEN.y + WIDE_MARGIN), SKY_LOW)
		for star: int in STARS:
			var spot: Vector2 = Vector2(
				fposmod(float(star) * 397.0, width) + left,
				fposmod(float(star) * 263.0, GROUND_Y * 0.7 + WIDE_MARGIN) - WIDE_MARGIN,
			)
			var glint: float = 0.5 + 0.5 * sin(time * 2.0 + float(star) * 1.7)
			draw_circle(spot, 1.6 + float(star % 3) * 0.7, Color(STAR_COLOR, 0.35 + 0.5 * glint))
		_draw_moon()
		_draw_tree_line(0.25, GROUND_Y - 60.0, 90.0, 38.0, HILL_COLOR, 3)
		draw_set_transform_matrix(get_layer_transform(0.35))
		for band: int in 3:
			var drift: float = sin(time * 0.3 + float(band)) * 60.0
			var mist: Rect2 = Rect2(left + drift, GROUND_Y - 170.0 + band * 55.0, width, 90.0)
			draw_rect(mist, Color(MIST_COLOR, 0.05))
		_draw_tree_line(0.6, GROUND_Y + 10.0, 260.0, 90.0, TREE_FAR_COLOR, 7)
		_draw_tree_line(0.85, GROUND_Y + 30.0, 420.0, 230.0, TREE_COLOR, 11)
		draw_set_transform_matrix(get_layer_transform(0.9))
		for fly: int in FIREFLIES:
			var base: Vector2 = Vector2(
				fposmod(float(fly) * 613.0, SCREEN.x + 800.0) - 400.0,
				GROUND_Y - 60.0 - fposmod(float(fly) * 157.0, 260.0),
			)
			var wander: Vector2 = Vector2(
				sin(time * 0.7 + float(fly)) * 40.0,
				cos(time * 0.9 + float(fly) * 1.3) * 25.0,
			)
			var pulse: float = 0.5 + 0.5 * sin(time * 3.0 + float(fly) * 2.1)
			draw_circle(base + wander, 10.0, Color(FIREFLY_COLOR, 0.08 * pulse))
			draw_circle(base + wander, 3.0, Color(FIREFLY_COLOR, 0.35 + 0.5 * pulse))


	## La luna, con su halo y unos craters.
	func _draw_moon() -> void:
		draw_set_transform_matrix(get_layer_transform(0.08))
		for ring: int in 5:
			var t: float = float(ring + 1) / 5.0
			draw_circle(
				MOON,
				MOON_RADIUS * (1.0 + t * 2.2),
				Color(MOON_COLOR, 0.05 * (1.0 - t * 0.7)),
			)
		draw_circle(MOON, MOON_RADIUS, MOON_COLOR)
		for crater: Vector3 in [
			Vector3(-22.0, -14.0, 13.0),
			Vector3(18.0, 10.0, 9.0),
			Vector3(-6.0, 26.0, 7.0),
		]:
			draw_circle(MOON + Vector2(crater.x, crater.y), crater.z, MOON_COLOR.darkened(0.12))


	## Una fila de pinos a `depth` de profundidad, con la base en `base_y`: altos `height` mas o menos
	## `spread`, de `color`. `layout` cambia donde va cada uno.
	func _draw_tree_line(
		depth: float,
		base_y: float,
		height: float,
		spread: float,
		color: Color,
		layout: int,
	) -> void:
		draw_set_transform_matrix(get_layer_transform(depth))
		var x: float = -WIDE_MARGIN * 2.0
		var index: int = 0
		while x < SCREEN.x + WIDE_MARGIN * 2.0:
			var wobble: float = fposmod(float(index * 37 + layout * 11), 17.0) / 17.0
			var tall: float = height + (wobble - 0.5) * 2.0 * spread
			var wide: float = tall * 0.42
			draw_rect(
				Rect2(x - wide * 0.06, base_y - tall * 0.25, wide * 0.12, tall * 0.25 + 600.0),
				color,
			)
			for tier: int in 3:
				var tier_top: float = base_y - tall + tier * tall * 0.22
				var tier_wide: float = wide * (0.55 + tier * 0.25)
				draw_colored_polygon(
					PackedVector2Array(
						[
							Vector2(x, tier_top),
							Vector2(x + tier_wide * 0.5, tier_top + tall * 0.42),
							Vector2(x - tier_wide * 0.5, tier_top + tall * 0.42),
						]
					),
					color,
				)
			x += wide * (0.75 + wobble * 0.9)
			index += 1


	## El suelo, la hierba (se mueve con el viento) y el hoyo de la corona: a la altura de las figuras.
	func _draw_ground() -> void:
		var left: float = -WIDE_MARGIN * 2.0
		var width: float = SCREEN.x + WIDE_MARGIN * 4.0
		var deep: float = SCREEN.y - GROUND_Y + WIDE_MARGIN
		for band: int in 4:
			var t: float = float(band) / 4.0
			draw_rect(
				Rect2(left, GROUND_Y + deep * t * 0.3, width, deep),
				GROUND_COLOR.darkened(t * 0.5),
			)
		draw_line(Vector2(left, GROUND_Y), Vector2(left + width, GROUND_Y), GROUND_LINE, 4.0)
		var blade_x: float = left
		var blade: int = 0
		while blade_x < left + width:
			var sway: float = sin(time * 1.6 + blade_x * 0.04) * 5.0
			var tall: float = 10.0 + fposmod(float(blade * 7), 9.0)
			draw_line(
				Vector2(blade_x, GROUND_Y + 2.0),
				Vector2(blade_x + sway, GROUND_Y - tall),
				GRASS_COLOR,
				2.0,
			)
			blade_x += 9.0 + fposmod(float(blade * 13), 7.0)
			blade += 1
		if time >= CROWN_LANDS:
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
		turn: float = 0.0,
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
			turn,
		)


	func _walk(
		actor: int,
		start: float,
		end: float,
		from_x: float,
		to_x: float,
		facing: int,
		turn: float = 0.0,
	) -> void:
		_stride(
			actor,
			start,
			end,
			from_x,
			to_x,
			facing,
			STEP * 2.0,
			ScenePose.WALK_A,
			ScenePose.WALK_B,
			false,
			turn,
		)


	## Andar pesado de Verde: cada paso un pisoton que hace temblar la escena.
	func _heavy_walk(
		actor: int,
		start: float,
		end: float,
		from_x: float,
		to_x: float,
		facing: int,
		turn: float = 0.0,
	) -> void:
		_stride(
			actor,
			start,
			end,
			from_x,
			to_x,
			facing,
			HEAVY_STEP,
			ScenePose.WALK_A,
			ScenePose.WALK_B,
			true,
			turn,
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
		turn: float = 0.0,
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
			).turned(turn)
			if thump and index % 2 == 1:
				shake_at(at, 6.0, 0.18)
				sound(at, SfxLibrary.LAND, -6.0)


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

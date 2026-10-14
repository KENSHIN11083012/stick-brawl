extends GutTest
## Impulso del golpe (docs/ESTILO.md, "golpe con impulso"): al empezar un ataque el atacante se
## lanza hacia donde golpea, el alcance efectivo crece con ese avance, y ni se sale de una
## plataforma por un toque ni se le estiran las articulaciones.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const ATTACKER: int = 0
const VICTIM: int = 1
const FLOOR_TOP: float = 0.0
const FLOOR_THICKNESS: float = 48.0
const SETTLE_TICKS: int = 120
## Esperas de un solo frame tras salir el golpe. Ojo: GUT cuenta `wait_physics_frames(1)` como 2 ticks
## reales (cuenta n + 1), asi que la ventana es de ~40 ticks.
const WINDOW_TICKS: int = 20
const AFTER_TICKS: int = 90
const MAX_SEPARATION: float = 6.0
## Avance minimo del centro en esa ventana (px). Medido: jab 36 px, golpe fuerte 74 px en suelo llano.
const MIN_JAB_ADVANCE: float = 12.0
const MIN_STRONG_ADVANCE: float = 20.0
## A esta distancia (entre caderas, sin apuntar) un jab sin impulso no llega y con impulso si.
## Medido (poses nuevas): sin impulso el jab llega hasta 68 px y con impulso hasta 88 px (pasos de 4 px).
const OUT_OF_REACH: float = 80.0
## Distancia de la cadera al borde de la plataforma desde la que un jab no debe tirar al jugador.
## Medido sin freno de borde: el jab desliza ~36 px y el fuerte ~74 px; desde 40 px el fuerte caia (con freno: ~25 y ~22 px).
const EDGE_MARGIN: float = 40.0

var _stickman: Stickman
var _input: PlayerInput
var _proposals: int = 0
## Id del ataque visto en el primer frame tras salir el golpe.
var _launched_id: int = 0


func before_each() -> void:
	_proposals = 0


func test_attacks_carry_a_lunge() -> void:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	assert_gt(jab.lunge_speed, 0.0, "el jab se impulsa")
	assert_gt(strong.lunge_speed, jab.lunge_speed, "el golpe cargado se impulsa mas")
	assert_eq(jab.validate().size(), 0)
	var bad: AttackData = jab.duplicate() as AttackData
	bad.lunge_speed = AttackData.MAX_LUNGE_SPEED + 1.0
	assert_eq(bad.validate().size(), 1, "un impulso pasado de rosca no valida")


func test_a_jab_on_the_ground_advances_toward_the_target_without_tearing_joints() -> void:
	_make_floor(-3000.0, 3000.0)
	_make_stickman(Vector2(0.0, FLOOR_TOP - CONFIG.stand_height))
	await wait_physics_frames(SETTLE_TICKS)
	var start_x: float = _stickman.get_center().x
	var worst: float = await _tap_and_watch(2)
	var advance: float = _stickman.get_center().x - start_x
	assert_gte(
		advance,
		MIN_JAB_ADVANCE,
		"el centro avanzo %.1f px en %d ticks (min %.0f)" % [advance, WINDOW_TICKS, MIN_JAB_ADVANCE],
	)
	assert_lte(worst, MAX_SEPARATION, "separacion maxima de articulaciones %.2f px" % worst)
	assert_gt(_stickman.get_last_lunge().x, 0.0, "el impulso fue hacia donde mira")
	assert_eq(_stickman.get_last_lunge().y, 0.0, "de pie no se impulsa en vertical")
	await wait_physics_frames(AFTER_TICKS)
	assert_true(_stickman.is_grounded(), "sigue de pie despues del golpe")


func test_a_charged_punch_lunges_further_than_a_jab() -> void:
	_make_floor(-3000.0, 3000.0)
	_make_stickman(Vector2(0.0, FLOOR_TOP - CONFIG.stand_height))
	await wait_physics_frames(SETTLE_TICKS)
	var start_x: float = _stickman.get_center().x
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var worst: float = await _tap_and_watch(strong.charge_ticks + 2)
	var advance: float = _stickman.get_center().x - start_x
	assert_eq(_launched_id, ContentDB.ATTACK_STRONG_PUNCH)
	assert_gte(
		advance,
		MIN_STRONG_ADVANCE,
		"el centro avanzo %.1f px en %d ticks (min %.0f)"
		% [advance, WINDOW_TICKS, MIN_STRONG_ADVANCE],
	)
	assert_lte(worst, MAX_SEPARATION, "separacion maxima de articulaciones %.2f px" % worst)


func test_the_lunge_extends_the_effective_reach() -> void:
	_make_floor(-3000.0, 3000.0)
	_make_stickman(Vector2(0.0, FLOOR_TOP - CONFIG.stand_height))
	var victim: Stickman = Stickman.create(
		CONFIG,
		VICTIM,
		Vector2(OUT_OF_REACH, FLOOR_TOP - CONFIG.stand_height),
		Color.RED,
	)
	victim.set_facing(-1)
	add_child_autofree(victim)
	await wait_physics_frames(SETTLE_TICKS)
	# Sin impulso, a esa distancia el jab no llega.
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	var still: AttackData = jab.duplicate() as AttackData
	still.lunge_speed = 0.0
	_stickman.get_attack_controller().setup(still, still)
	await _tap_and_watch(2)
	await wait_physics_frames(AFTER_TICKS)
	assert_eq(_proposals, 0, "sin impulso, a %.0f px el jab no llega" % OUT_OF_REACH)
	_proposals = 0
	# Con impulso, el mismo jab conecta.
	_stickman.get_attack_controller().setup(jab, jab)
	await _tap_and_watch(2)
	await wait_physics_frames(AFTER_TICKS)
	assert_eq(_proposals, 1, "con impulso, a %.0f px el jab conecta" % OUT_OF_REACH)


func test_a_jab_near_the_edge_does_not_throw_the_player_off() -> void:
	await _check_edge(2, EDGE_MARGIN)


func test_a_charged_punch_near_the_edge_does_not_throw_the_player_off() -> void:
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	await _check_edge(strong.charge_ticks + 2, EDGE_MARGIN)


func test_the_edge_brake_leaves_the_lunge_whole_when_the_ground_goes_on() -> void:
	var edge: float = 600.0
	_make_floor(-3000.0, edge)
	_make_stickman(Vector2(edge - 300.0, FLOOR_TOP - CONFIG.stand_height))
	await wait_physics_frames(SETTLE_TICKS)
	await _tap_and_watch(2)
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	assert_almost_eq(
		_stickman.get_last_lunge().x,
		jab.lunge_speed,
		0.01,
		"con suelo delante, impulso entero",
	)


func test_the_edge_brake_cuts_the_lunge_close_to_the_edge() -> void:
	var edge: float = 200.0
	_make_floor(-3000.0, edge)
	_make_stickman(Vector2(edge - EDGE_MARGIN, FLOOR_TOP - CONFIG.stand_height))
	await wait_physics_frames(SETTLE_TICKS)
	await _tap_and_watch(2)
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	var cut: float = _stickman.get_last_lunge().x
	assert_lt(cut, jab.lunge_speed, "cerca del borde el impulso se recorta (%.0f px/s)" % cut)
	assert_gt(cut, 0.0, "pero a 40 px aun cabe algo")


## Un golpe de `hold_ticks` ticks con la cadera a `margin` px del borde: el atacante sigue sobre la
## plataforma (la cadera no pasa del borde y esta en el suelo) tras el golpe.
func _check_edge(hold_ticks: int, margin: float) -> void:
	var edge: float = 200.0
	_make_floor(-3000.0, edge)
	_make_stickman(Vector2(edge - margin, FLOOR_TOP - CONFIG.stand_height))
	await wait_physics_frames(SETTLE_TICKS)
	await _tap_and_watch(hold_ticks)
	await wait_physics_frames(AFTER_TICKS)
	assert_true(_stickman.is_grounded(), "sigue en la plataforma")
	assert_lt(
		_stickman.get_center().x,
		edge,
		"la cadera no paso del borde (x = %.1f)" % _stickman.get_center().x,
	)


func test_in_the_air_the_lunge_follows_the_aim() -> void:
	_make_stickman(Vector2(0.0, -400.0))
	await wait_physics_frames(4)
	assert_false(_stickman.is_grounded())
	var aim: Vector2 = Vector2(1.0, 1.0).normalized()
	_input.aim = aim
	var before: Vector2 = _stickman.get_velocity()
	_input.set_held(AttackController.BUTTON, true)
	await wait_physics_frames(2)
	_input.set_held(AttackController.BUTTON, false)
	await wait_physics_frames(1)
	var lunge: Vector2 = _stickman.get_last_lunge()
	assert_gt(lunge.x, 0.0, "hacia delante")
	assert_gt(lunge.y, 0.0, "y hacia abajo, como se apunta")
	var gained: Vector2 = _stickman.get_velocity() - before
	assert_gt(gained.x, 0.5 * lunge.x, "el centro de masas gano velocidad hacia donde se apunta")


## Mantiene el boton `hold_ticks` ticks, lo suelta y sigue WINDOW_TICKS ticks desde que sale el
## golpe. Devuelve la mayor separacion de articulaciones vista.
func _tap_and_watch(hold_ticks: int) -> float:
	var seq_before: int = _stickman.get_attack_seq()
	_input.set_held(AttackController.BUTTON, true)
	await wait_physics_frames(hold_ticks)
	_input.set_held(AttackController.BUTTON, false)
	var worst: float = 0.0
	for tick: int in 4:
		await wait_physics_frames(1)
		if _stickman.get_attack_seq() != seq_before:
			break
	assert_ne(_stickman.get_attack_seq(), seq_before, "el golpe salio")
	_launched_id = _stickman.get_attack_id()
	for tick: int in WINDOW_TICKS:
		await wait_physics_frames(1)
		worst = maxf(worst, _stickman.get_max_joint_separation())
	return worst


func _make_stickman(hip: Vector2) -> void:
	_stickman = Stickman.create(CONFIG, ATTACKER, hip, Color.WHITE)
	_input = PlayerInput.new()
	_stickman.input = _input
	_stickman.hit_proposed.connect(_on_hit_proposed)
	add_child_autofree(_stickman)


func _on_hit_proposed(_proposal: HitProposal) -> void:
	_proposals += 1


func _make_floor(from_x: float, to_x: float) -> void:
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.collision_layer = Layers.WORLD_SOLID
	floor_body.collision_mask = 0
	floor_body.position = Vector2((from_x + to_x) * 0.5, FLOOR_TOP + FLOOR_THICKNESS * 0.5)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(to_x - from_x, FLOOR_THICKNESS)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	floor_body.add_child(shape_node)
	add_child_autofree(floor_body)
